# Evidence-informed design

Initial review date: 2026-12-17. This is a targeted starting review, not a systematic review. FocusPet Mobile is a productivity companion, not treatment or a clinical device.

| Source | Finding relevant to design | Limits |
| --- | --- | --- |
| [NICE NG87](https://www.nice.org.uk/guidance/ng87/chapter/recommendations) | Individual environmental modifications and structured support for adults with ADHD; reduce distraction and use shorter focus periods when appropriate. | Recommendations concern care and environmental support, not validation of a smartphone shield. |
| [Australian ADHD clinical guideline](https://adhdguideline.aadpa.com.au/wp-content/uploads/2024/06/Australian-Clinical-Practice-Guideline-For-ADHD-June-2024.pdf) | Adult cognitive-behavioural interventions and modifications of routines, tasks and environments. | No specific application, pet or fixed timer is endorsed. |
| [Liu et al. (2026), adult CBT meta-analysis](https://doi.org/10.1016/j.jad.2025.121107) | Fourteen randomized trials: benefits for core ADHD symptoms and executive function. | No overall significant effects for self-evaluation or quality of life; not evidence for a particular digital reminder. |
| [López-Pinar et al. (2026), adult CBT functional outcomes](https://doi.org/10.1016/j.brat.2026.105026) | Functional gains, particularly occupational functioning. | Heterogeneity, risk of bias, reliance on self-report and short follow-up. |
| [Antshel et al. (2026), digital CBT RCT](https://doi.org/10.1177/10870547251384462) | CBT-informed app improved some symptoms and ADHD-related quality of life; organizational/time-management/planning behaviors partly mediated inattention improvements. | Functional impairment did not significantly improve; waitlist control; different multicomponent intervention. |

## Translation

- **Guideline-aligned:** user-selected focus period, explicit environmental distraction controls and one concrete next step.
- **Indirect/extrapolated:** a visible timer, a cumulative usage budget, a notification and a deliberate pause screen may make distracting behavior more noticeable.
- **Unvalidated product hypotheses:** the fox, the threshold, the wording and the shield interaction themselves. Never claim these treats ADHD or reduces symptoms. Do not make a user feel guilty for resting.
- **Autonomy:** alert-only mode is the default. A shield is explicitly chosen; it includes a way to end the session. No forced streaks, inferential monitoring or productivity scores.

Review recent adult ADHD guidelines, systematic reviews and randomized digital intervention research before substantial releases. Document population, design, outcomes, limitations, certainty, conflicts of interest and specific relevance. Test personal usefulness and annoyance using voluntary feedback rather than interpreting device usage as a clinical measurement.

## Platform references

- [Apple: Family Controls](https://developer.apple.com/documentation/familycontrols)
- [Apple: What's new in Screen Time API (individual authorization)](https://developer.apple.com/videos/play/wwdc2022/110336/)
- [Apple: DeviceActivityEvent](https://developer.apple.com/documentation/deviceactivity/deviceactivityevent)
- [Apple: minimum monitoring interval](https://developer.apple.com/documentation/deviceactivity/deviceactivitycenter/monitoringerror/intervaltooshort)
- [Apple: ManagedSettingsUI](https://developer.apple.com/documentation/managedsettingsui)
- [Apple: requesting Family Controls entitlement](https://developer.apple.com/documentation/familycontrols/requesting-the-family-controls-entitlement)
