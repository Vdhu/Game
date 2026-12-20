# Systems

Keep future gameplay systems independently testable and decoupled from the player controller. Prefer typed signals/interfaces and resources for configuration. No global singleton is introduced in this foundation; add autoloads only when a concrete shared lifetime is needed.
