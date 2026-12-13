# QA v1.9 Connected World

Recovered from completed previous local build, prior commit was interrupted. Source 1cafa21c8087650a025c91c8e992070660293340; APK ab67b288c7202cd1ef7b7bb06c8f616d8ad0ba6c; SHA-256 2dc5788d4d4908d38ffae07258aa8cce84dd61f1025a815892acad1b29387722. 
- Previous test report: 57,600 x 0.25 s simulation steps over 4h; 14,400 sampled train-car position checks, no sampled centers below 2.2 units, 230/231 completed protected passages, 694 bus-to-rail work arrivals and 685 home returns, 392 conserved inhabitants. Manual conflicting departure held, legacy migration and walking tested. Final smoke/teardown in long test timed out; independent release smoke passed.
- Original v1.x signer and package az.demo.hybrid3d, versionCode 10, versionName 1.9. Device installation/GPU/native storage not tested.
- Two passenger services share one conservative reserved block. Freight independent; no arbitrary routing, fixed timetables, crossing protection or physical pedestrian bridge traversal.
