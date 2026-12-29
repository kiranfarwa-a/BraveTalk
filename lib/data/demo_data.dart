import '../domain/viva.dart';

/// Sample practice data, so every screen can be shown without doing a viva first.
/// The ids are fixed: loading twice does not create copies.
List<Viva> demoVivas(DateTime now) {
  String day(int ahead) => DateTime(now.year, now.month, now.day + ahead).toIso8601String().substring(0, 10);
  return [
    Viva(
      id: 'demo-1',
      title: 'Library Management System (sample)',
      details: 'A web system to issue and return books. Tools: MySQL, PHP, HTML and CSS.',
      language: 'en-US',
      attempts: [42, 55, 71],
      weak: ['Normalisation'],
      card: ['Explain the problem in one line.', 'Draw the ER diagram.', 'Say why you chose MySQL.', 'Explain third normal form.', 'Name one limitation.'],
      examDate: day(5),
      plan: ['Revise normalisation with one table example', 'Practise the ER diagram explanation', 'Prepare testing answers', 'Full mock viva'],
      done: [0],
      topics: {'Normalisation': 4, 'Database design': 8, 'Testing': 6, 'Project overview': 9},
    ),
    Viva(
      id: 'demo-2',
      title: 'Computer Networks lab terminal (sample)',
      details: 'OSI model, TCP and UDP, IP addressing, HTTP and DNS.',
      language: 'en-US',
      attempts: [58, 66],
      weak: ['Subnetting'],
      examDate: day(12),
      topics: {'Subnetting': 5, 'TCP and UDP': 8, 'DNS': 7},
    ),
    Viva(
      id: 'demo-3',
      title: 'Smart Attendance App (sample)',
      details: 'A Flutter app that records class attendance with QR codes.',
      language: 'en-US',
    ),
  ];
}
