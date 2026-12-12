import ProfileLaws

/- An ordered fragment projected onto IDs and explicit outgoing references.
   Local record validity and vocabulary agreement are premises of linking.
   No decidable equality or choice is needed for these interface laws. -/
namespace SCIR.Fragments

variable {α : Type}

structure Entry (α : Type) where
  key : α
  refs : List α

abbrev Fragment (α : Type) := List (Entry α)

def Provides (d : Fragment α) (k : α) : Prop := ∃ r ∈ d, r.key = k
def Uses (d : Fragment α) (k : α) : Prop := ∃ r ∈ d, k ∈ r.refs
def Needs (d : Fragment α) (k : α) : Prop := Uses d k ∧ ¬Provides d k
def Closed (d : Fragment α) : Prop := ∀ k, Uses d k → Provides d k
def Apart (a b : Fragment α) : Prop := ∀ k, Provides a k → Provides b k → False

variable (a b c : Fragment α) (k : α)

theorem provides_append : Provides (a ++ b) k ↔ Provides a k ∨ Provides b k := by
  constructor
  · rintro ⟨r, h, e⟩
    exact (List.mem_append.mp h).imp (fun x => ⟨r, x, e⟩) (fun x => ⟨r, x, e⟩)
  · rintro (⟨r, h, e⟩ | ⟨r, h, e⟩)
    · exact ⟨r, List.mem_append.mpr (.inl h), e⟩
    · exact ⟨r, List.mem_append.mpr (.inr h), e⟩

theorem uses_append : Uses (a ++ b) k ↔ Uses a k ∨ Uses b k := by
  constructor
  · rintro ⟨r, h, e⟩
    exact (List.mem_append.mp h).imp (fun x => ⟨r, x, e⟩) (fun x => ⟨r, x, e⟩)
  · rintro (⟨r, h, e⟩ | ⟨r, h, e⟩)
    · exact ⟨r, List.mem_append.mpr (.inl h), e⟩
    · exact ⟨r, List.mem_append.mpr (.inr h), e⟩

theorem needs_append :
    Needs (a ++ b) k ↔ (Needs a k ∨ Needs b k) ∧ ¬(Provides a k ∨ Provides b k) := by
  unfold Needs
  rw [uses_append, provides_append]
  constructor
  · rintro ⟨h, n⟩
    exact ⟨h.imp (fun u => ⟨u, fun p => n (.inl p)⟩) (fun u => ⟨u, fun p => n (.inr p)⟩), n⟩
  · exact fun h => ⟨h.1.imp And.left And.left, h.2⟩

theorem link_associative :
    (Apart a b ∧ Apart (a ++ b) c) ↔ (Apart b c ∧ Apart a (b ++ c)) := by
  constructor
  · rintro ⟨ab, abc⟩
    constructor
    · exact fun i p => abc i ((provides_append a b i).mpr (.inr p))
    · intro i p q
      exact ((provides_append b c i).mp q).elim (ab i p)
        (abc i ((provides_append a b i).mpr (.inl p)))
  · rintro ⟨bc, abc⟩
    constructor
    · exact fun i p q => abc i p ((provides_append b c i).mpr (.inl q))
    · intro i p q
      exact ((provides_append a b i).mp p).elim
        (fun s => abc i s ((provides_append b c i).mpr (.inr q))) (fun s => bc i s q)

theorem linked_closed :
    Closed (a ++ b) ↔
    (∀ i, Uses a i → Provides a i ∨ Provides b i) ∧
    (∀ i, Uses b i → Provides a i ∨ Provides b i) := by
  constructor
  · intro h
    exact ⟨fun i u => (provides_append a b i).mp (h i ((uses_append a b i).mpr (.inl u))),
      fun i u => (provides_append a b i).mp (h i ((uses_append a b i).mpr (.inr u)))⟩
  · exact fun h i u => (provides_append a b i).mpr
      (((uses_append a b i).mp u).elim (h.1 i) (h.2 i))

def Edge (d : Fragment α) (x y : α) : Prop := ∃ r ∈ d, r.key = x ∧ y ∈ r.refs

theorem reachable_provided {s : α → Prop} (h : Closed a) (roots : ∀ i, s i → Provides a i)
    (path : Reach (Edge a) s k) : Provides a k := by
  apply least_closed roots _ path
  rintro _ j _ ⟨r, m, _, e⟩
  exact h j ⟨r, m, e⟩

end SCIR.Fragments
