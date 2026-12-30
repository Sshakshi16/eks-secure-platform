# Kyverno policies

All policies run in `Enforce` mode and apply only to namespaces labeled `security-baseline=enforced`.
This keeps system namespaces (kube-system, argocd, kyverno, falco) untouched.
