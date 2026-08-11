# Troubleshooting

The four situations that most often derail a testing pass, and the response that does not weaken the
suite. Read when one of them comes up.

**"The test is red and I cannot tell why."** Do not touch the assertion. Read the failure message, then confirm the oracle against the requirement. Only after the requirement is confirmed is the production code the suspect.

**"Making this testable requires changing the production code."** Usually correct and usually worth it — hard-to-test is a design signal, most often a hidden dependency that should be a parameter. Propose the change; do not reach for a partial mock of the subject to avoid it.

**"The user asked for 100% coverage."** Say plainly what the number will and will not buy, then write the tests that pin real behavior and report which paths are covered by tests that could actually fail. Do not manufacture assertion-free tests to reach a threshold.

**"The existing suite is all mocks and I am asked to add one more like it."** Add the useful test at the right level and flag the pattern in one line. Do not silently propagate the anti-pattern, and do not refactor the whole suite uninvited.
