import '../domain/viva.dart';

/// Sample practice data, so every screen can be shown without doing a viva first.
/// The ids are fixed: loading twice does not create copies.
List<Viva> demoVivas(DateTime now) {
  String day(int ahead) => DateTime(now.year, now.month, now.day + ahead).toIso8601String().substring(0, 10);

  // Weak topics are the ones scored below 6, as after a real viva.
  Viva sample(int n, String title, String details, List<int> attempts, Map<String, int> topics,
          {int? inDays, List<String>? plan, List<int>? done, List<String>? card, String language = 'en-US'}) =>
      Viva(
        id: 'demo-$n',
        title: title,
        details: 'Sample data. $details',
        language: language,
        attempts: attempts,
        topics: topics,
        weak: [for (final t in topics.entries) if (t.value < 6) t.key],
        examDate: inDays == null ? '' : day(inDays),
        plan: plan,
        done: done,
        card: card,
      );

  return [
    sample(1, 'Library Management System',
        'A web system to issue, return and search books and to calculate fines. Tools: PHP, MySQL, HTML and CSS.',
        [42, 55, 63, 71], {'Project overview': 9, 'Database design': 8, 'Normalisation': 4, 'Testing': 6, 'Security': 5},
        inDays: 5,
        plan: ['Revise normalisation with the book and member tables', 'Explain how passwords are protected', 'Prepare three test cases', 'Full mock viva'],
        done: [0],
        card: ['State the problem in one line.', 'Draw the ER diagram from memory.', 'Say why MySQL was chosen.', 'Explain third normal form with one table.', 'Name one limitation and its fix.']),
    sample(2, 'Computer Networks lab terminal',
        'OSI model, TCP and UDP, IP addressing and subnetting, HTTP and DNS.',
        [48, 58, 66], {'OSI model': 8, 'TCP and UDP': 8, 'Subnetting': 5, 'DNS': 7, 'HTTP': 6},
        inDays: 12,
        plan: ['Solve five /26 and /27 subnet questions', 'Compare TCP and UDP with two examples', 'Trace a DNS lookup', 'Full mock viva'],
        done: [0, 1]),
    sample(3, 'Smart Attendance App',
        'A Flutter app that marks class attendance by scanning a QR code. Data is stored in Firebase.',
        [60, 74, 82], {'Project overview': 9, 'Flutter widgets': 8, 'Firebase': 7, 'Security': 6, 'Testing': 8},
        inDays: 20),
    sample(4, 'Database Systems viva',
        'ER modelling, keys, joins, normalisation and transactions.',
        [35, 47, 52], {'Keys': 7, 'Joins': 6, 'Normalisation': 4, 'Transactions': 3, 'ER modelling': 8},
        inDays: 8,
        plan: ['Learn the four ACID properties with a bank example', 'Practise inner and outer joins', 'Normalise one table to third normal form', 'Full mock viva'],
        done: []),
    sample(5, 'Online Food Ordering Website',
        'Customers browse a menu, order food and track the order. Tools: React, Node.js and MongoDB.',
        [68, 79], {'Project overview': 8, 'React components': 7, 'REST API': 8, 'MongoDB': 5, 'Deployment': 6}),
    sample(6, 'Hospital Appointment System',
        'Patients book appointments and doctors manage their schedule. Built in Java with MySQL.',
        [55, 61], {'Requirements': 8, 'UML diagrams': 5, 'Design patterns': 4, 'Testing': 7}),
    sample(7, 'Plant Disease Detection',
        'A model that classifies leaf photos as healthy or diseased. Tools: Python and TensorFlow.',
        [50, 64, 70, 85], {'Dataset': 8, 'Model training': 8, 'Evaluation metrics': 6, 'Overfitting': 9, 'Deployment': 7},
        inDays: 30),
    sample(8, 'Software Construction terminal',
        'Refactoring, design patterns, version control, testing and code review.',
        [], {}),
  ];
}
