# Manager HTTP migration integration regressions

After a clean manager build, run from `ts/nni_manager` using the pinned Node interpreter and a fresh output directory outside the source tree:

```sh
python3 -I -B test/integration/httpMigration/run.py /absolute/path/to/node /absolute/path/to/empty-report-directory
```

Use a disposable HOME/TMPDIR and a network namespace that allows loopback only. These POSIX loopback fixtures require OpenSSL. They use synthetic credentials and do not contact Kubernetes, Azure or an identity provider. The runner retains raw output and independently qualifies every scenario; a failing group is not a pass. Azure teardown injection and provisioning host boundaries are fixture controls, not live-service validation. Run the existing TypeScript transport and REST suites as well.
