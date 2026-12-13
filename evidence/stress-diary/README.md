# Stress diary

Every member runs the three experiments on their own computer (Ubuntu, Kali, WSL or a VM):

1. CPU: `yes > /dev/null &` for 2 minutes, then kill it
2. Disk: `fallocate -l 1G big.tmp`, then delete it
3. Memory: open many tabs or programs

`bash tools/stress.sh` runs them and writes the times to `<user>-<host>.md` in this folder.
For each experiment add: a screenshot of the pet changing mood (username and hostname
visible in the terminal) and the matching lines from `history.csv`.
