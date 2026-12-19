def evaluate_risk(
    progress_pct: float,
    overdue_unapproved_count: int,
    unanswered_follow_ups: int,
    days_to_next_due: int | None,
    expected_progress_pct: float = 50.0,
) -> str:
    """Clasificación de riesgo configurable según reglas institucionales."""
    if overdue_unapproved_count >= 1 or unanswered_follow_ups >= 2:
        return "high"
    if progress_pct < expected_progress_pct or (
        days_to_next_due is not None and days_to_next_due <= 5 and progress_pct < 100
    ):
        return "medium"
    return "low"
