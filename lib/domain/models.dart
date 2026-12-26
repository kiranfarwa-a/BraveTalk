class Answer {
  Answer(this.question, this.text, this.topic, this.score, this.feedback, this.modelAnswer, this.action);
  final String question, text, topic, feedback, modelAnswer, action;
  final int score;
}

class Review {
  Review(this.score, this.covered, this.missing, this.advice);
  final int score;
  final List<String> covered, missing;
  final String advice;
}
