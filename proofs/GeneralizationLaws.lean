import SubstitutionLaws

/- First-order syntactic anti-unification of two ground trees. No reserved
   labels, binding syntax, sequence variables or equations. A variable is the
   ordered pair at a disagreement. Equal pairs share one variable everywhere,
   including under different parents. The pair is a mathematical name. A
   realization can intern the distinct pairs in first-occurrence order. -/
namespace SCIR.Generalization
open SCIR.Symbols (Tree)
open SCIR.Substitution (Pattern substitute instantiate)

variable {S V W : Type}

abbrev Gap (S : Type) := Tree S × Tree S

/-- Total instantiation with a ground assignment. -/
def fill (ρ : V → Tree S) : Pattern S V → Tree S
  | .var v => ρ v
  | .node h cs => .node h (cs.map (fill ρ))

theorem fill_instantiates (ρ : V → Tree S) (p : Pattern S V) :
    instantiate (fun v => some (ρ v)) p = some (fill ρ p) :=
  Pattern.rec
    (motive_1 := fun t => instantiate (fun v => some (ρ v)) t = some (fill ρ t))
    (motive_2 := fun ts => ts.mapM (instantiate (fun v => some (ρ v))) =
      some (ts.map (fill ρ)))
    (fun _ => by simp [instantiate, fill])
    (fun _ _ ih => by simp [instantiate, fill, ih]) rfl
    (fun _ _ ih ihs => by simp [List.mapM_cons, ih, ihs]) p

theorem fill_substitute (σ : V → Pattern S W) (ρ : W → Tree S) (p : Pattern S V) :
    fill ρ (substitute σ p) = fill (fun v => fill ρ (σ v)) p :=
  Pattern.rec
    (motive_1 := fun t => fill ρ (substitute σ t) = fill (fun v => fill ρ (σ v)) t)
    (motive_2 := fun ts => (ts.map (substitute σ)).map (fill ρ) =
      ts.map (fill (fun v => fill ρ (σ v))))
    (fun _ => by simp [substitute, fill])
    (fun _ _ ih => by simp only [substitute, fill]; rw [ih]) rfl
    (fun _ _ ih ihs => by simp [ih, ihs]) p

variable [DecidableEq S]

mutual
  def lgg : Tree S → Tree S → Pattern S (Gap S)
    | .node h xs, .node k ys =>
        if h = k ∧ xs.length = ys.length then .node h (pairs xs ys)
        else .var (.node h xs, .node k ys)
  /-- Internal zipper, used only at equal arity. -/
  def pairs : List (Tree S) → List (Tree S) → List (Pattern S (Gap S))
    | x :: xs, y :: ys => lgg x y :: pairs xs ys
    | _, _ => []
end

theorem reconstruct (a b : Tree S) :
    fill Prod.fst (lgg a b) = a ∧ fill Prod.snd (lgg a b) = b := by
  refine Tree.rec
    (motive_1 := fun t => ∀ u, fill Prod.fst (lgg t u) = t ∧ fill Prod.snd (lgg t u) = u)
    (motive_2 := fun ts => ∀ us : List (Tree S), ts.length = us.length →
      (pairs ts us).map (fill Prod.fst) = ts ∧ (pairs ts us).map (fill Prod.snd) = us)
    ?_ ?_ ?_ a b
  · intro h xs ih u
    cases u with
    | node k ys =>
      rw [lgg]
      by_cases ok : h = k ∧ xs.length = ys.length
      · obtain ⟨heads, sizes⟩ := ok
        obtain ⟨l, r⟩ := ih ys sizes
        simp [fill, heads, sizes, l, r]
      · simp [ok, fill]
  · intro us sizes
    cases us with
    | nil => simp [pairs]
    | cons y ys => cases sizes
  · intro x xs ih rest us sizes
    cases us with
    | nil => cases sizes
    | cons y ys =>
      have len : xs.length = ys.length := Nat.succ.inj sizes
      obtain ⟨l, r⟩ := ih y
      obtain ⟨ls, rs⟩ := rest ys len
      simp [pairs, l, r, ls, rs]

/-- Every common template specializes to the computed one. A generalization
    merely reconstructing the inputs would not imply this direction. -/
theorem least (p : Pattern S V) (ρ τ : V → Tree S) :
    lgg (fill ρ p) (fill τ p) = substitute (fun v => lgg (ρ v) (τ v)) p := by
  refine Pattern.rec
    (motive_1 := fun t => lgg (fill ρ t) (fill τ t) =
      substitute (fun v => lgg (ρ v) (τ v)) t)
    (motive_2 := fun ts => pairs (ts.map (fill ρ)) (ts.map (fill τ)) =
      ts.map (substitute (fun v => lgg (ρ v) (τ v))))
    ?_ ?_ ?_ ?_ p
  · intro v
    simp [fill, substitute]
  · intro h cs ih
    simp only [fill, substitute]
    rw [lgg]
    simp [ih]
  · simp [pairs]
  · intro x xs ih rest
    simp [pairs, ih, rest]

theorem least_of_instances {a b : Tree S} (p : Pattern S V) (ρ τ : V → Tree S)
    (l : fill ρ p = a) (r : fill τ p = b) :
    ∃ σ : V → Pattern S (Gap S), substitute σ p = lgg a b :=
  ⟨fun v => lgg (ρ v) (τ v), by rw [← l, ← r]; exact (least p ρ τ).symm⟩

end SCIR.Generalization

-- Distinct orientations of a mismatch need independent variables. The first
-- pair recurs below a different head. Test with a third assignment, since both
-- reconstructions alone would also pass for independent fresh occurrences.
namespace SCIR.Generalization
open SCIR.Symbols (Tree)

private def atom (s : String) : Tree String := .node s []
private def specimen (x y : Tree String) : Tree String := .node "P" [x, .node "Q" [x], y]

#guard (fill (fun pair => if pair = (atom "a", atom "b") then atom "X" else atom "Y")
  (lgg (specimen (atom "a") (atom "b")) (specimen (atom "b") (atom "a"))) =
  specimen (atom "X") (atom "Y"))
#guard (fill (fun _ => atom "X") (lgg (atom "a") (.node "a" [atom "a"])) = atom "X")
#guard (fill (fun _ => atom "X") (lgg (atom "a") (atom "a")) = atom "a")

#print axioms reconstruct
#print axioms least_of_instances
#print axioms fill_substitute
#print axioms lgg
end SCIR.Generalization
