"""Sample service with deliberately planted insecure code for the SAST gate."""
import subprocess
import yaml


def load_config(path):
    # BAD: yaml.load without a safe loader -> arbitrary object construction
    with open(path) as fh:
        return yaml.load(fh.read())


def ping(host):
    # BAD: shell=True with untrusted input -> command injection
    return subprocess.run("ping -c1 " + host, shell=True, capture_output=True)


def render(expr):
    # BAD: eval on caller-supplied data
    return eval(expr)
