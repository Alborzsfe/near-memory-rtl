.PHONY: test model synth clean
model:
	python3 model/reference.py

test: model
	mkdir -p build
	iverilog -g2012 -s tb -o build/tb rtl/banked_reduce.sv tests/tb.sv
	vvp build/tb

synth:
	mkdir -p build
	yosys -p 'read_verilog -sv rtl/banked_reduce.sv; hierarchy -top banked_reduce; proc; opt; memory; opt; check -assert; stat' > build/synth.log
	tail -n 25 build/synth.log

clean:
	rm -rf build
