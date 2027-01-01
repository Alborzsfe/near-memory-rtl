import random
import sys
import unittest
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1]/"model"))
from reference import reduce_words

def schedule(memory,base,count,stride,threshold):
    # Explicit independent event simulation: issue contiguous requests until
    # first bank conflict, then restart with a fresh bank mask.
    if count and (base<0 or base+(count-1)*stride>=len(memory)):
        return 1,0,0,0
    cycles=total=matches=i=0
    while i<count:
        used=set()
        for _ in range(4):
            if i==count:
                break
            a=base+i*stride
            if a%4 in used:
                break
            used.add(a%4)
            value=memory[a]
            if value>=threshold:
                total+=value
                matches+=1
            i+=1
        cycles+=1
    return 0,total,matches,cycles

class ReferenceTests(unittest.TestCase):
    def test_all_strides(self):
        memory=list(range(1024))
        for stride in range(17):
            for base in [0,1,1023,1024]:
                for count in [0,1,2,3,4,5,8,32]:
                    for threshold in [0,511,1024]:
                        args=(memory,base,count,stride,threshold)
                        self.assertEqual(schedule(*args),reduce_words(*args))
    def test_random(self):
        rng=random.Random(43)
        memory=[rng.randrange(65536) for _ in range(1024)]
        for _ in range(2000):
            args=(memory,rng.randrange(1100),rng.randrange(256),
                  rng.randrange(12),rng.randrange(65536))
            self.assertEqual(schedule(*args),reduce_words(*args))
    def test_overflow_boundary(self):
        memory=[65535]*1024
        self.assertEqual(reduce_words(memory,0,65535,0,65535),
                         (0,65535*65535,65535,65535))
        self.assertEqual(reduce_words(memory,65535,65535,65535,0),(1,0,0,0))
    def test_empty(self):
        self.assertEqual(reduce_words([1],65535,0,65535,65535),(0,0,0,0))

if __name__=='__main__': unittest.main()
