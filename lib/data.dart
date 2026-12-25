import 'package:flutter/material.dart';

class Scenario {
  const Scenario(this.title, this.person, this.level);
  final String title, person, level;
}

class Category {
  const Category(this.name, this.icon, this.color, this.scenarios);
  final String name;
  final IconData icon;
  final Color color;
  final List<Scenario> scenarios;
}

const categories = [
  Category('University', Icons.school, Color(0xFF5B3DF5), [
    Scenario('Ask for a deadline extension', 'My teacher', 'Medium'),
    Scenario('Ask why I got low marks', 'My teacher', 'Hard'),
    Scenario('Tell a teammate they are not doing their share', 'My teammate', 'Hard'),
  ]),
  Category('Career', Icons.work, Color(0xFF00897B), [
    Scenario('Answer "Tell me about yourself" in an interview', 'The interviewer', 'Easy'),
    Scenario('Negotiate my internship stipend', 'The HR manager', 'Hard'),
    Scenario('Ask a senior to be my mentor', 'A senior engineer', 'Medium'),
  ]),
  Category('Friends and family', Icons.people, Color(0xFFE65100), [
    Scenario('Say no to a friend who wants to copy my assignment', 'My friend', 'Medium'),
    Scenario('Explain my career choice to my parents', 'My parent', 'Hard'),
    Scenario('Apologise for missing an important day', 'My friend', 'Easy'),
  ]),
  Category('Everyday life', Icons.storefront, Color(0xFFC2185B), [
    Scenario('Return a faulty product', 'A shopkeeper', 'Easy'),
    Scenario('Complain politely about slow internet', 'A support agent', 'Medium'),
  ]),
];

const lessons = {
  'Ask for something': ['Start politely: "Do you have a minute?"', 'Say clearly what you need.', 'Give one honest reason.', 'Offer a solution: "Could I submit it on Monday?"'],
  'Say no politely': ['"I understand, but I can\'t do that."', 'Keep your reason short.', 'Offer other help: "I can explain the topic to you."'],
  'Give feedback': ['Talk about the action, not the person.', '"I noticed the last task is still pending."', '"How can we finish it together?"'],
  'Stay calm': ['Pause and breathe before you answer.', 'Speak slowly.', '"Let me think about that for a moment."'],
  'Interview confidence': ['Use Present, Past, Future to introduce yourself.', 'Give one real example.', 'End with why you want this role.'],
};
