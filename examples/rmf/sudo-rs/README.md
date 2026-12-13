Here is how to launch a [Risk Management Framework](https://csrc.nist.gov/projects/risk-management/about-rmf) analysis on [sudo-rs](https://github.com/trifectatechfoundation/sudo-rs):

```bash
# get the awp repo
git clone git@github.com:canonical/awp.git
cd awp/
# create a directory named `sudo-rs-analyze` (or any other name) to analyze a rust program
./auto-wp.py --rust sudo-rs-analyze
cd sudo-rs-analyze
# we need `libpam0g` for sudo-rs:
sed -i 's/^apt-get install tmux curl$/& libpam0g-dev/' .workshop/autowp-packages/hooks/setup-base
# install lxd if not installed
sudo snap install --channel=6/stable lxd
# install workshop if not installed
sudo snap install --classic workshop
# now launch  the Workshop:
workshop launch
workshop shell
```

Now in the workshop type: (the shell opens in /project)
```bash
git clone --branch v0.2.15 --depth 1 https://github.com/trifectatechfoundation/sudo-rs.git sudo-rs
claude --dangerously-skip-permissions   # workshop only; log in with /login the first time
```

`--dangerously-skip-permissions` lets the agent run every command without asking. Use it only
here, inside the disposable workshop container (whose network is not confined); on the host,
start the agent without it and approve actions, or allow only the commands you trust
(`permissions` in `.claude/settings.json` or `opencode.json`).

Now in Claude type
```
/time-loop sudo-rs 96
```
Using that I found [this issue](f20-report.md) actually reported 1 hour earlier than me by [Squell](https://github.com/trifectatechfoundation/sudo-rs/issues/1728).

