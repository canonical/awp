import sys,re
def secs(p):
    d={};cur=None
    for l in open(p,errors='replace'):
        m=re.search(r'(tests/\S+\.rs): failure',l)
        if m: cur=m.group(1); d[cur]=[]; continue
        if re.match(r'\d+ failures? out of|error: test failed|rc=',l): cur=None
        if cur: d[cur].append(l)
    return d
a,b=secs(sys.argv[1]),secs(sys.argv[2])
for k in sorted(set(a)|set(b)):
    print(k, 'only-'+('base' if k not in b else 'new') if (k in a)!=(k in b) else ('same' if a[k]==b[k] else 'DIFFERENT'))
