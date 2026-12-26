/// The three examiners of a panel viva. One AI model plays all three roles.
class PanelMember {
  const PanelMember(this.name, this.focus, this.pitch);
  final String name, focus;

  /// Voice pitch, so the examiners sound different.
  final double pitch;
}

const panel = [
  PanelMember('Supervisor', 'design choices, tools, implementation and testing', 1.0),
  PanelMember('External examiner', 'theory, limitations, security and comparison with other work', 0.8),
  PanelMember('HOD', 'the problem, the users, real-world value and future impact', 1.2),
];
