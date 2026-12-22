# SR-00 | 0.3.25-rc1 baseline regression protocol
2026-12-23. Source fa41e0f1d143aa481e7d24e063e1fd4d97f0152f. Test with unchanged emulator settings and no retries masking crashes. Synthetic data only.
 
## Historical evidence
0.3.23-rc1, run 49626595084, job 152835986822, diagnostics 16922595580, ZIP CRC OK. After 8 of 42 tests the process terminated during PlanningLifecycleTest.budgetGoalAndJournalPersistAsOneSnapshot. Crash buffer 19:36:41 PID 6484 com.finpocket.budget.test, SIGSEGV SEGV_MAPERR at address zero, frame 0 unknown, frame 1 dalvik-jit-code-cache androidx.compose.material3.AlertDialogKt.AlertDialogContent, frames 3 and 5 AlertDialogImpl. Earlier ReferenceQueueDaemon exception belongs to a different process, Google Play Services PID 4509. This is not proof of a database defect or a JIT defect.
 
## Current evidence required
Run existing validation against both 4096 and 16384 profile. Preserve normal JIT, full instrumentation, native alignment, JVM, lint and R8 smoke. Review connected XML for named case, failures, skipped and missing tests. Compare crash-buffer process, PC and stack with historical signature. If recurrence, isolate dialog lifecycle and compare interpreter-only diagnostic separately without replacing default lane. Keep gate open for unmeasured performance or missing evidence. Record job IDs and artifact integrity before advancing.
