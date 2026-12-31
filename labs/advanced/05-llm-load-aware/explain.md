## What solve changed, and why

**Change:** replaced the picker's `random-picker` profile with scorers for queue depth, KV-cache use and
prefix cache, then restarted the picker.
**Why:** a random choice keeps sending work to the busy replica. Scorers rate each pod from its live metrics.
The restart is needed because the configuration is read at start.

**Avoid mistakes**
- A plugin must be referenced in `schedulingProfiles`; declaring it does nothing.
- Measure before and after with many requests, not one.
- Do not "solve" it by removing the busy replica: capacity is still needed when it recovers.
