# Code Quality Config Overrides

This project's own additions to [code-quality-config](https://github.com/zodac/code-quality-config).

| File                                 | What it does                                                                                   |
|--------------------------------------|------------------------------------------------------------------------------------------------|
| [`gate.d/boms.sh`](./gate.d/boms.sh) | Fails if `pom.xml` imports a BOM, or has the version of one that the monthly update would miss |
