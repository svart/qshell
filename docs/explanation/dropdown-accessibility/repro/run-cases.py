import json
import os
import pathlib
import signal
import shutil
import subprocess
import time

base = pathlib.Path(__file__).resolve().parent
env = os.environ.copy()
env['XDG_STATE_HOME'] = str(base / 'state')
env.pop('LD_PRELOAD', None)
env.pop('WAYLAND_DEBUG', None)
deskctl = shutil.which('deskctl')
if deskctl is None:
    raise SystemExit('deskctl must be available on PATH')

def ctl(*args, extra=None):
    e = env.copy()
    if extra: e.update(extra)
    r = subprocess.run([deskctl, 'nested', *args], env=e, text=True,
                       capture_output=True, check=True)
    return json.loads(r.stdout) if r.stdout.strip() else None

results = {}
for case in ['baseline-pointer', 'baseline-atspi-nograb', 'fixed-pointer', 'fresh-atspi-grab']:
    extra = {'WAYLAND_DEBUG': 'client'}
    if case in ['fixed-pointer', 'fresh-atspi-grab']:
        extra['LD_PRELOAD'] = str(base / 'include-popups.so')
    if case == 'fresh-atspi-grab':
        ctl('move', '600', '300')  # No pointer event delivered to the new app.
    app = ctl('run', '--', 'qs', '-p', str(base / 'shell.qml'), extra=extra)
    try:
        for _ in range(30):
            try:
                opener = ctl('a11y', 'find', '--app', str(app['pid']), '--name',
                             'Open non-grabbing popup' if case == 'baseline-atspi-nograb'
                             else 'Open grabbing popup')
            except subprocess.CalledProcessError:
                opener = []  # The new process may not have registered on AT-SPI yet.
            if opener: break
            time.sleep(.1)
        assert opener, (case, 'opener missing')
        if case in ['baseline-pointer', 'fixed-pointer']:
            ctl('click', '--at', '90,25')
        else:
            ctl('a11y', 'act', opener[0]['id'])
        time.sleep(.3)
        tree = ctl('a11y', 'tree', '--app', str(app['pid']), '--all')
        nodes = ctl('a11y', 'find', '--app', str(app['pid']), '--name', 'Popup action button')
        if nodes: ctl('a11y', 'act', nodes[0]['id'])
        ctl('key', 'Escape')
        time.sleep(.3)
        after = ctl('a11y', 'find', '--app', str(app['pid']), '--name', 'Popup action button')
        log = pathlib.Path(app['log']).read_text()
        (base / (case + '.log')).write_text(log)
        results[case] = dict(pid=app['pid'], tree=tree, found=nodes, after_escape=after,
                             messages=[l for l in log.splitlines() if 'POPUP ' in l],
                             protocol=[l for l in log.splitlines() if
                                       ('xdg_popup' in l and ('.grab(' in l or '.popup_done(' in l))
                                       or ('wl_keyboard' in l and ('.enter(' in l or '.key(' in l))])
        print(case, json.dumps({k: v for k,v in results[case].items() if k != 'tree'}), flush=True)
    finally:
        try: os.kill(app['pid'], signal.SIGTERM)
        except ProcessLookupError: pass
        time.sleep(.15)
(base / 'cases.json').write_text(json.dumps(results, indent=2))
