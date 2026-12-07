"""Remediated twin of the vulnerable sample — passes every gate."""
import ipaddress
import subprocess
import yaml


def load_config(path):
    with open(path) as fh:
        return yaml.safe_load(fh.read())


def ping(host):
    # validate, then pass args as a list (no shell)
    ipaddress.ip_address(host)
    return subprocess.run(["ping", "-c1", host], capture_output=True)


def render(expr, allowed):
    # look up from an allowlist instead of evaluating
    return allowed[expr]
