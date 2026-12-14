# Code smell baseline

Applies even when the repo documents no standards (after Fowler, *Refactoring*, ch. 3). Two rules bind it:
- **The repo overrides.** A documented repo standard or an established codebase pattern always wins; where it endorses something below, don't flag it.
- **Always a judgement call.** Report each as "possible <smell>", severity Low or Medium, never Critical/High. Skip anything tooling already enforces.

Each smell: what it is → how to fix. Match it against the changed lines only.

- **Mysterious name**: a function, variable, or type whose name doesn't reveal what it does or holds. → Rename it; if no honest name comes, the design is murky.
- **Duplicated code**: the same logic shape appears in more than one hunk or file of the change. → Extract the shared shape; call it from both.
- **Feature envy**: a method that reaches into another object's data more than its own. → Move it onto the data it envies.
- **Data clumps**: the same few fields or parameters keep travelling together. → Bundle them into one type and pass that.
- **Primitive obsession**: a primitive or string standing in for a domain concept. → Give the concept its own small type.
- **Repeated switches**: the same `switch`/`if` cascade on the same type recurs. → Polymorphism, or one lookup table both sites share.
- **Shotgun surgery**: one logical change forces scattered edits across many files. → Gather what changes together into one module.
- **Divergent change**: one file or module is edited for several unrelated reasons. → Split so each changes for one reason.
- **Speculative generality**: abstractions, parameters, or hooks for needs the requirements don't have. → Delete; inline until a real need shows.
- **Message chains**: long `a.b().c().d()` navigation the caller shouldn't depend on. → Hide the walk behind one method on the first object.
- **Middle man**: a class or function that mostly delegates onward. → Remove it; call the real target directly.
- **Refused bequest**: a subclass or implementer that ignores or overrides most of what it inherits. → Replace inheritance with composition.
