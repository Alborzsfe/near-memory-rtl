module banked_reduce (
    input logic clk, rst,
    input logic wr_valid,
    output logic wr_ready,
    input logic [9:0] wr_addr,
    input logic [15:0] wr_data,

    input logic cmd_valid,
    output logic cmd_ready,
    input logic [15:0] cmd_base, cmd_count, cmd_stride, cmd_threshold,
    output logic out_valid,
    input logic out_ready,
    output logic out_error,
    output logic [63:0] out_sum,
    output logic [15:0] out_count,
    output logic [31:0] out_cycles
);
    // Word address: low 2 bits choose bank, upper 8 bits choose row.
    logic [15:0] mem [0:3][0:255];
    typedef enum logic [1:0] {IDLE, SCAN, RESULT} state_t;
    state_t state;
    logic [31:0] address;
    logic [15:0] remaining, stride, threshold;
    logic [63:0] sum;
    logic [15:0] match_count;
    logic [31:0] cycles;

    logic [31:0] last_addr;
    logic [31:0] candidate;
    logic [3:0] bank_used;
    logic [2:0] issued, selected;
    logic [63:0] partial_sum;
    logic stop_issue;
    logic [15:0] data_word;

    assign wr_ready = (state == IDLE);
    // Writes take priority when both request channels are asserted.
    assign cmd_ready = (state == IDLE) && !wr_valid;
    assign out_valid = (state == RESULT);
    assign last_addr = {16'b0,cmd_base} +
         (({16'b0,cmd_count} - 32'd1) * {16'b0,cmd_stride});

    always_comb begin
        bank_used = '0;
        issued = '0;
        selected = '0;
        partial_sum = '0;
        stop_issue = 0;
        candidate = '0;
        data_word = '0;
        for (integer i=0; i<4; i=i+1) begin
            candidate = address + i * {16'b0,stride};
            if (state == SCAN && i < remaining && !stop_issue) begin
                if (bank_used[candidate[1:0]]) begin
                    stop_issue = 1;
                end else begin
                    bank_used[candidate[1:0]] = 1;
                    issued = issued + 1'b1;
                    data_word = mem[candidate[1:0]][candidate[9:2]];
                    if (data_word >= threshold) begin
                        selected = selected + 1'b1;
                        partial_sum = partial_sum + {48'b0,data_word};
                    end
                end
            end
        end
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
            address <= '0;
            remaining <= '0;
            stride <= '0;
            threshold <= '0;
            sum <= '0;
            match_count <= '0;
            cycles <= '0;
            out_error <= 0;
            out_sum <= '0;
            out_count <= '0;
            out_cycles <= '0;
        end else begin
            case (state)
                IDLE: begin
                    if (wr_valid)
                        mem[wr_addr[1:0]][wr_addr[9:2]] <= wr_data;
                    else if (cmd_valid) begin
                        out_error <= 0;
                        out_sum <= 0;
                        out_count <= 0;
                        out_cycles <= 0;
                        if (cmd_count == 0) state <= RESULT;
                        else if (cmd_base >= 1024 || last_addr >= 1024) begin
                            out_error <= 1;
                            state <= RESULT;
                        end else begin
                            address <= {16'b0,cmd_base};
                            remaining <= cmd_count;
                            stride <= cmd_stride;
                            threshold <= cmd_threshold;
                            sum <= 0;
                            match_count <= 0;
                            cycles <= 0;
                            state <= SCAN;
                        end
                    end
                end
                SCAN: begin
                    sum <= sum + partial_sum;
                    match_count <= match_count + {13'b0,selected};
                    cycles <= cycles + 1;
                    address <= address + issued * {16'b0,stride};
                    remaining <= remaining - {13'b0,issued};
                    if (remaining == {13'b0,issued}) begin
                        out_sum <= sum + partial_sum;
                        out_count <= match_count + {13'b0,selected};
                        out_cycles <= cycles + 1;
                        state <= RESULT;
                    end
                end
                RESULT: if(out_ready) state <= IDLE;
                default: state <= IDLE;
            endcase
        end
    end
endmodule
