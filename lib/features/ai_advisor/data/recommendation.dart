class Recommendation {
  final String title;
  final String description;

  /// Event category to open, or null when there is nothing to base it on.
  final String? category;

  const Recommendation(this.title, this.description, this.category);
}

const _paths = {
  'Mobile': 'Cross-Platform Mobile Expert',
  'AI': 'AI Engineering Mastery',
  'Web': 'Full-Stack Web Development',
  'Cloud': 'Cloud Architecture Path',
  'DevOps': 'Cloud Infrastructure Architect',
  'Design': 'Product Design Excellence',
};

/// Suggests a path from the categories of the events a user marked.
Recommendation recommend(Iterable<String> categories) {
  final counts = <String, int>{};
  for (final category in categories) {
    if (_paths.containsKey(category)) {
      counts[category] = (counts[category] ?? 0) + 1;
    }
  }
  if (counts.isEmpty) {
    return const Recommendation(
      'Find your learning path',
      'Mark events you are interested in to get a suggestion.',
      null,
    );
  }
  final top = counts.entries.reduce((a, b) => b.value > a.value ? b : a);
  return Recommendation(
    _paths[top.key]!,
    'You marked ${top.value} ${top.key} '
    '${top.value == 1 ? 'event' : 'events'}.',
    top.key,
  );
}
