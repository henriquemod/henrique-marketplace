---
name: to-prd
description: Writes a Product Requirements Document (PRD) to tasks/prd-[feature-name].md. Use only when the user types /to-prd or names this skill. Do not auto-trigger on "write a spec", tickets, or implementation. Not for Jira (jira-communication), pull requests (pr-principles), or spec-driven execution (tlc-spec-driven).
license: CC-BY-4.0
disable-model-invocation: true
metadata:
  author: Henrique Souza
  version: 1.0.0
---

# To PRD

Write the requirements document. Do not implement.

Explicit invocation only (`disable-model-invocation: true`). Never auto-trigger.

## Route

| Request | Go to |
| --- | --- |
| File or comment on a Jira ticket | `utils:jira-communication` |
| Open a pull request | `engineer:pr-principles` |
| Spec → Design → Tasks → Execute | `tlc:tlc-spec-driven` |

## Questions

Ask only where the brief is ambiguous. Cap at 3–5. Wait for answers before writing. Skip the quiz if the brief already names the problem, the actor, the scope, and what done looks like.

Cover the gaps, not a fixed set:

- Problem / goal
- Core actions
- What it must not do
- How done is judged

Lettered options so the user can answer `1A, 2C, 3B`:

```
1. What is the primary goal of this feature?
   A. Improve user onboarding experience
   B. Increase user retention
   C. Reduce support burden
   D. Other: [please specify]

2. Who is the target user?
   A. New users only
   B. Existing users only
   C. All users
   D. Admin users only

3. What is the scope?
   A. Minimal viable version
   B. Full-featured implementation
   C. Just the backend/API
   D. Just the UI
```

## PRD structure

### 1. Introduction / Overview
The feature and the problem it solves.

### 2. Goals
Specific, measurable objectives.

### 3. User Stories
Each story is small enough for one focused session.

```markdown
### US-001: [Title]
**Description:** As a [user], I want [feature] so that [benefit].

**Acceptance Criteria:**
- [ ] Specific verifiable criterion
- [ ] Another criterion
- [ ] Relevant automated checks pass
- [ ] **[UI stories only]** Verify the UI in the browser
```

Acceptance criteria must be verifiable. "Works correctly" is bad. "Button shows confirmation dialog before deleting" is good. Every UI story includes the browser check.

### 4. Functional Requirements
Numbered, unambiguous:

- `FR-1: The system must allow users to...`
- `FR-2: When a user clicks X, the system must...`

### 5. Non-Goals (Out of Scope)
What this feature will not include.

### 6. Design Considerations (Optional)
UI/UX requirements, mockup links, existing components to reuse.

### 7. Technical Considerations (Optional)
Constraints, integration points, performance.

### 8. Success Metrics
How success is measured. Prefer a number.

### 9. Open Questions
Only what the PRD itself left unresolved. Do not re-open a decision already stated as a requirement.

## Save

- Path: `tasks/prd-[feature-name].md` (kebab-case), unless the user named another path
- Create `tasks/` if it is missing
- Do not overwrite an existing file without asking

## Checklist

- [ ] Asked questions only where the brief was ambiguous, or skipped if it was not
- [ ] Incorporated the answers
- [ ] User stories are small and specific
- [ ] Functional requirements are numbered and unambiguous
- [ ] Non-goals define the boundary
- [ ] Saved under `tasks/prd-[feature-name].md` (or the path the user named)

## Example

Read `references/example-prd.md` only when the section list is not enough to shape the document.
