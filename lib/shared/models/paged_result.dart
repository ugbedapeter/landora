/// One page of results from a paginated query.
class PagedResult<T> {
  const PagedResult({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.total,
  });

  final List<T> items;

  /// Zero-based page index.
  final int page;
  final int pageSize;

  /// Total matching rows across all pages.
  final int total;

  bool get hasMore => (page + 1) * pageSize < total;
}
