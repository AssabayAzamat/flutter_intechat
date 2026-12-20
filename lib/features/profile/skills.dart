const kMaxSkills = 12;
const kMaxSkillLength = 24;
const kHeadlineLimit = 80;

/// "Flutter, dart ,, FLUTTER" -> [Flutter, dart]: trimmed, without repeats
/// (ignoring case), cut to the limits.
List<String> parseSkills(String input) {
  final seen = <String>{};
  final skills = <String>[];
  for (final part in input.split(RegExp(r'[,\n]'))) {
    var skill = part.trim();
    if (skill.isEmpty) continue;
    if (skill.length > kMaxSkillLength) {
      skill = skill.substring(0, kMaxSkillLength);
    }
    if (!seen.add(skill.toLowerCase())) continue;
    skills.add(skill);
    if (skills.length == kMaxSkills) break;
  }
  return skills;
}
