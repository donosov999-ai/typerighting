# Shared ecosystem packages — pinned copies

Teacher cabinet (contract ecosystem.coach/2, TeamOps epic 892cd2c3, task 71f5fd3f).
Source: psygames-native branch claude/coach-step-data, commit ad72bd747bb45686cfea9a93bc976aa016db3440 (`git archive`; coach/3.2 — step data; PR #484, NOT in main yet; server migration v3_2 must be applied before shipping custom-text steps):

| package | version | git tree | SHA256 of the archive |
|---|---|---|---|
| ecosystem_account | 0.1.8 | 6ae5aaca | 3cf5a9e9083fe05e8bad31d44e4686cc970df3a453e7191e182b8cc2b2547bbe |
| ecosystem_coach | 0.2.0 | 6dc4af9d | cc3161d6add651fbf5ff30ae95fdb51306be99d15e01920163dde68497a649cb |

Archives: ~/dev/psygames-checkpoints/coach2-ad72bd747bb45686cfea9a93bc976aa016db3440/ (made with `git archive` from the commit, 12.11).
Do not edit here — update only by a new pinned archive from the coordinator (psygames-claude-mac).
pubspec.lock of each package is dropped (the app's lock rules).
