import Lake
open Lake DSL System

/-- The lean-sqlite sources (`..`) built with Leaner's C for every module, keeping Lean's data layout (`-Z no-unbox`):
Leaner's other passes without its unboxed layouts, whose conversions at Lean-ABI boundaries (closures) cost more than they
save here (README.md, Benchmarks). -/
package «lean-sqlite-leaner-nounbox» where
  moreLinkArgs := #["-Wl,--gc-sections"]
  enableArtifactCache := true
  restoreAllArtifacts := true

/-- Leaner's toolchain options (`-K cc= lto= leanrt= ld= relr= pie= cflags=`, `-K build=dev`), passed on to Leaner. -/
def leanerConfig : Lean.NameMap String :=
  [(`build, get_config? build), (`opt, get_config? opt), (`selfopt, get_config? selfopt), (`symbols, get_config? symbols),
   (`args, get_config? args), (`split, get_config? split), (`passcache, get_config? passcache), (`cc, get_config? cc), (`lto, get_config? lto),
   (`leanrt, get_config? leanrt), (`ld, get_config? ld), (`relr, get_config? relr), (`pie, get_config? pie), (`cflags, get_config? cflags)].foldl
    (fun m (k, v) => match v with | some v => m.insert k v | none => m) {}

meta if get_config? leaner |>.isSome then
require leaner from (get_config? leaner).get! with leanerConfig
else
require leaner from git "https://github.com/jgetzel/leaner" @ "main" with leanerConfig

module_data leanerO : FilePath

/-- Every module: all functions, Lean's layout. In the modules where a fused `List.range` loop under `-Z no-unbox` emits C
that does not compile (an undeclared `x_0`, at f78b82312f), loop fusion is off. -/
def leanerArgsOf : Lean.Name → Array String
  | `LSql.Compile | `LSql.Exec | `LSql.Check | `LSql.Shell | `Main => #["-Z", "no-unbox", "-Z", "disable=fuse"]
  | _ => #["-Z", "no-unbox"]

module_facet leanerArgs (mod : Module) : Option (Array String) := return .pure (some (leanerArgsOf mod.name))

lean_lib LSql where
  srcDir := ".."
  nativeFacets := fun _ => #[(⟨Module.facetKind ++ `leanerO, FamilyOut.fam_eq⟩ : ModuleFacet FilePath)]

@[default_target]
lean_exe lsqlite3 where
  srcDir := ".."
  root := `Main
  moreLinkArgs := #["@.lake/build/leaner-link.args"]
  nativeFacets := fun _ => #[(⟨Module.facetKind ++ `leanerO, FamilyOut.fam_eq⟩ : ModuleFacet FilePath)]
