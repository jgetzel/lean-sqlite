import Lake
open Lake DSL System

/-- lean-sqlite: a clone of sqlite3 in Lean (stock build; leaner/ builds the same sources with Leaner). -/
package «lean-sqlite» where
  moreLeancArgs := #["-O3"]

@[default_target]
lean_lib LSql

@[default_target]
lean_exe lsqlite3 where
  root := `Main

/-- The unit tests (#guard and the Tests module's cases). -/
lean_lib Tests


/-- The totality and no-panic gate (Gate.lean); run by check.sh, not part of the executable. -/
lean_exe gate where
  root := `Gate

/-- Theorems about lean-sqlite (LSqlProofs.lean); not part of the executable. -/
lean_lib LSqlProofs
