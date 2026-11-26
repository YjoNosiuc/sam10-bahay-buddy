#!/usr/bin/env python3
"""Automation 3 (nightly; --probe every 15 min): ask the model the invented-FAQ questions with the SAME system prompt
the web app uses, score keyword matches, publish PassRate / AnswersFailed / EmptyAnswer to CloudWatch."""
import json, os, re, subprocess, sys, time, urllib.request, urllib.error
region = re.search(r'REGION=(\S+)', open('/opt/sam10/site.conf').read()).group(1)
os.environ['AWS_DEFAULT_REGION'] = region
key = subprocess.check_output(['aws','ssm','get-parameter','--name','/sam10/gemini-api-key','--with-decryption','--query','Parameter.Value','--output','text']).decode().strip()
iid = open('/opt/sam10/state/iid').read().strip()
prompt = open('/opt/sam10/state/prompt.txt').read()
cases = [l.rstrip('\n').split('@@') for l in open('/opt/sam10/tests/cases.txt') if l.strip() and not l.startswith('#')]
probe = '--probe' in sys.argv
if probe: cases = cases[:1]
log = open('/var/log/sam10/quality.log', 'a')
def ask(q):
    body = json.dumps({"systemInstruction":{"parts":[{"text":prompt}]},"contents":[{"role":"user","parts":[{"text":q}]}],
                       "generationConfig":{"temperature":0.2}}).encode()
    for attempt in range(4):
        r = urllib.request.Request('https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent', body,
              {'Content-Type':'application/json','x-goog-api-key':key})
        try:
            d = json.load(urllib.request.urlopen(r, timeout=90))
            return d['candidates'][0]['content']['parts'][0].get('text','') , None
        except urllib.error.HTTPError as e:
            if e.code in (429,500,503) and attempt < 3: time.sleep(15); continue
            return '', 'HTTP %d' % e.code
        except Exception as e:
            return '', type(e).__name__
passed = failed = empty = 0
for q, pat in [(c[0], c[1]) for c in cases]:
    a, err = ask(q)
    if err: failed += 1; res = 'ERROR ' + err
    elif not a.strip(): empty += 1; res = 'EMPTY'
    elif re.search(pat, a, re.I): passed += 1; res = 'PASS'
    else: res = 'FAIL'
    log.write(json.dumps({"ts": time.strftime('%FT%TZ', time.gmtime()), "mode": "probe" if probe else "full", "q": q, "expect": pat, "result": res, "answer": a[:300]}) + '\n')
    print(res, '|', q, '|', a[:120].replace('\n', ' '))
    time.sleep(7)  # stay under the free-tier rate limit
n = len(cases)
m = [("AnswersFailedPercent", 100.0*failed/n), ("EmptyAnswer", float(empty))]
if not probe: m.append(("PassRatePercent", 100.0*passed/n))
for name, v in m:
    subprocess.run(['aws','cloudwatch','put-metric-data','--namespace','SAM10','--dimensions','InstanceId='+iid,'--metric-name',name,'--value',str(v)])
line = "%s quality %s n=%d pass=%d failed=%d empty=%d" % (time.strftime('%FT%TZ', time.gmtime()), 'probe' if probe else 'full', n, passed, failed, empty)
open('/var/log/sam10/automation.log', 'a').write(line + '\n'); print(line)
