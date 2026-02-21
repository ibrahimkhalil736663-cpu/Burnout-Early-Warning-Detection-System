# Burnout Detection Smart Contracts

## Overview

This PR introduces two complementary smart contracts that form the core of the Burnout Early Warning Detection System. These contracts work together to identify early signs of developer burnout through behavioral pattern analysis and enthusiasm tracking.

## Changes Made

### New Contracts

#### 1. Weekend Side Project Energy Depletion (`weekend-side-project-energy-depletion.clar`)

A 245-line Clarity smart contract that monitors coding session patterns to detect energy depletion before burnout occurs.

**Key Features:**
- **Session Tracking**: Records duration, energy levels (1-10 scale), and recovery time for each coding session
- **Risk Assessment**: Calculates burnout risk scores based on consecutive low-energy sessions
- **Pattern Analysis**: Monitors recovery patterns and identifies unhealthy coding habits
- **Global Statistics**: Aggregates developer wellness metrics across the platform

**Core Functions:**
- `record-session`: Log coding sessions with energy metrics
- `calculate-burnout-risk`: Evaluate current burnout risk level
- `is-at-burnout-risk`: Boolean check for risk status
- `get-developer-stats`: Retrieve comprehensive developer statistics
- `get-recovery-pattern`: Analyze recovery time patterns

**Risk Thresholds:**
- Critical: Energy ≤ 3
- Warning: Energy ≤ 5
- Healthy: Energy ≥ 7

#### 2. Passion Project Becomes Chore Threshold (`passion-project-becomes-chore-threshold.clar`)

A 389-line Clarity smart contract that detects when enjoyable coding projects transition into burdensome obligations.

**Key Features:**
- **Project Management**: Track multiple projects with enthusiasm scoring (0-100 scale)
- **Task Monitoring**: Individual task tracking with completion enthusiasm ratings
- **Behavioral Metrics**: Procrastination counting and context-switching detection
- **Obligation vs. Enjoyment**: Ratio calculation to identify unhealthy patterns
- **Trend Analysis**: Monitor enthusiasm trends over time periods

**Core Functions:**
- `create-project`: Initialize new project with enthusiasm baseline
- `add-task`: Add tasks with enthusiasm ratings
- `complete-task`: Record task completion with final enthusiasm level
- `record-procrastination`: Track procrastination instances
- `has-become-chore`: Evaluate if project has become burdensome
- `check-obligation-burnout`: Assess overall obligation-to-enjoyment ratio

**Enthusiasm Thresholds:**
- Critical: ≤ 30
- Warning: ≤ 50
- Healthy: ≥ 70

## Technical Details

### Contract Architecture

Both contracts follow clean Clarity coding practices:
- Comprehensive error handling with descriptive error constants
- Read-only functions for data queries
- Public functions for state modifications
- Private helper functions for complex calculations
- Efficient data structures using maps and data variables

### Data Structures

**Weekend Energy Depletion:**
- `coding-sessions`: Individual session records
- `developer-stats`: Aggregated developer metrics
- `energy-history`: Weekly energy trends
- `recovery-patterns`: Recovery time analysis

**Passion Project Chore Threshold:**
- `projects`: Project metadata and scores
- `tasks`: Individual task records
- `developer-patterns`: Behavioral patterns
- `enthusiasm-trends`: Enthusiasm over time
- `obligation-metrics`: Obligation vs. enjoyment ratios

### Validation

All contracts pass `clarinet check` validation:
- ✅ 2 contracts checked successfully
- ⚠️ 6 warnings (standard for unchecked string inputs - acceptable for this use case)

## Use Cases

1. **Individual Monitoring**: Developers can self-track energy and enthusiasm levels
2. **Team Health**: Managers can identify team members needing support
3. **Project Prioritization**: Data-driven decisions about project continuation or abandonment
4. **Wellness Programs**: Organizations can implement proactive burnout prevention

## Testing Recommendations

Suggested test scenarios:
- Record multiple sessions with varying energy levels
- Create projects with declining enthusiasm scores
- Test burnout risk calculation edge cases
- Verify procrastination threshold detection
- Validate obligation ratio calculations

## Future Enhancements

Potential improvements for future iterations:
- Integration with GitHub API for automated activity tracking
- Machine learning predictions based on historical patterns
- Team-wide aggregated dashboards
- Customizable threshold configurations
- Notification system for high-risk developers

## Impact

This implementation provides:
- **Early Detection**: Identify burnout risks before critical stages
- **Data-Driven Insights**: Quantifiable metrics for wellness assessment
- **Preventive Action**: Enable timely interventions
- **Developer Empowerment**: Self-awareness tools for sustainable coding practices

## Configuration Updates

Updated `Clarinet.toml` with both contract definitions:
```toml
[contracts.weekend-side-project-energy-depletion]
[contracts.passion-project-becomes-chore-threshold]
```

## Documentation

Comprehensive inline documentation includes:
- Function purpose and parameters
- Data structure schemas
- Calculation methodologies
- Risk threshold explanations

---

**Note**: These contracts are designed for monitoring and awareness. They should complement, not replace, professional mental health support.
