module

import Lean
open Lean

def panicking : List Name :=
  [`panic, `panicCore, `panicWithPos, `panicWithPosWithDecl]

def forbiddenAxioms : List Name :=
  [`sorryAx, `Lean.ofReduceBool, `Lean.ofReduceNat]

def isPanicking (env : Environment) (n : Name) : Bool :=
  panicking.contains n || (`Lean.Loop).isPrefixOf n ||
  (match env.find? n with
   | some (.thmInfo _) => false
   | _ => n.isStr && (n.getString!.endsWith "!" || n.getString!.endsWith "!Internal"))

def inProject (env : Environment) (mods : Array Name) (n : Name) : Bool :=
  match env.getModuleIdxFor? n with
  | some i => let m := mods[i.toNat]!; m.getRoot == `LSql || m == `Main
  | none => false

def ctorIdxAux (env : Environment) (n : Name) : Bool :=
  let base := if n.isStr && n.getString! == "_impl" then n.getPrefix else n
  base.isStr && base.getString! == "ctorIdx" && Compiler.getImplementedBy? env base == some (base.str "_impl")

def findings (env : Environment) : Array String := Id.run do
  let mods := env.header.moduleNames
  let mut out := #[]
  for (n, ci) in env.constants.toList do
    unless inProject env mods n do continue
    if n.isStr && n.getString! == "_unsafe_rec" then
      match env.find? n.getPrefix with
      | some (.defnInfo d) => if d.safety == .safe then continue
      | _ => pure ()
    if ctorIdxAux env n then continue
    if ci.isUnsafe then out := out.push s!"{n}: unsafe"
    if ci.isPartial then out := out.push s!"{n}: partial"
    if let .opaqueInfo _ := ci then out := out.push s!"{n}: opaque (partial def?)"
    if (Compiler.getImplementedBy? env n).isSome then out := out.push s!"{n}: implemented_by"
    if isExtern env n then out := out.push s!"{n}: extern"
    if let some v := ci.value? (allowOpaque := true) then
      for c in v.getUsedConstants do
        if isPanicking env c then out := out.push s!"{n}: references {c}"
        if forbiddenAxioms.contains c then out := out.push s!"{n}: references axiom {c}"
  return out

public def main : IO UInt32 := do
  initSearchPath (← findSysroot)
  let env ← importModules #[{module := `LSql}, {module := `Main}] {} 0
  let mut out := findings env
  unless env.contains `main do out := out.push "main: not found"
  if env.contains `main then
    let (ax, _) ← (collectAxioms `main : CoreM _).toIO { fileName := "", fileMap := default } { env }
    for a in forbiddenAxioms do
      if ax.contains a then out := out.push s!"main: depends on axiom {a}"
  for l in out.qsort (· < ·) do IO.eprintln l
  return if out.isEmpty then 0 else 1
