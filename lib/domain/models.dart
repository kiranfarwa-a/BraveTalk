class Answer {
  Answer(this.question, this.text, this.topic, this.score, this.feedback, this.modelAnswer, this.action, {this.examiner = ''});
  final String question, text, topic, feedback, modelAnswer, action;
  final int score;

  /// Panel member who asked, empty in a normal viva.
  final String examiner;
}

class Review {
  Review(this.score, this.covered, this.missing, this.advice);
  final int score;
  final List<String> covered, missing;
  final String advice;
}
