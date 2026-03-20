/// States for the custom refresh indicator.
enum RefreshState {
  /// The indicator is not visible.
  idle,

  /// The user is pulling down.
  pulling,

  /// The user has pulled past the threshold.
  armed,

  /// Refresh callback is executing.
  refreshing,

  /// Animating back to idle.
  collapsing;

  bool get isIdle => this == idle;

  bool get isPulling => this == pulling;

  bool get isArmed => this == armed;

  bool get isRefreshing => this == refreshing;

  bool get isCollapsing => this == collapsing;
}
