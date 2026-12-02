/// "agora", "5 min", "3 h", "2 d" ou a data (dd/mm) para coisas antigas.
String timeAgo(DateTime date, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).difference(date);
  if (diff.inMinutes < 1) return 'agora';
  if (diff.inHours < 1) return '${diff.inMinutes} min';
  if (diff.inDays < 1) return '${diff.inHours} h';
  if (diff.inDays < 7) return '${diff.inDays} d';
  final d = date.day.toString().padLeft(2, '0');
  final m = date.month.toString().padLeft(2, '0');
  return date.year == (now ?? DateTime.now()).year
      ? '$d/$m'
      : '$d/$m/${date.year}';
}
