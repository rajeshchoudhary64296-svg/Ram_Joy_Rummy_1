enum QuizDifficulty {
  easy,
  medium,
  hard,
}

class MathQuestion {
  final String questionText;
  final List<String> options;
  final int correctOptionIndex;

  const MathQuestion({
    required this.questionText,
    required this.options,
    required this.correctOptionIndex,
  });

  // Easy Questions Bank (Addition, Subtraction, Simple Multiplication)
  static const List<MathQuestion> easyBank = [
    MathQuestion(
      questionText: '12 + 15 = ?',
      options: ['25', '27', '29'],
      correctOptionIndex: 1,
    ),
    MathQuestion(
      questionText: '35 - 18 = ?',
      options: ['17', '18', '19'],
      correctOptionIndex: 0,
    ),
    MathQuestion(
      questionText: '4 × 6 = ?',
      options: ['20', '24', '28'],
      correctOptionIndex: 1,
    ),
    MathQuestion(
      questionText: '50 - 22 = ?',
      options: ['28', '26', '30'],
      correctOptionIndex: 0,
    ),
    MathQuestion(
      questionText: '9 × 3 = ?',
      options: ['24', '27', '30'],
      correctOptionIndex: 1,
    ),
    MathQuestion(
      questionText: '18 + 24 = ?',
      options: ['40', '42', '44'],
      correctOptionIndex: 1,
    ),
    MathQuestion(
      questionText: '60 - 25 = ?',
      options: ['35', '30', '40'],
      correctOptionIndex: 0,
    ),
  ];

  // Medium Questions Bank (Division, Mixed Operations, Two-digit calculations)
  static const List<MathQuestion> mediumBank = [
    MathQuestion(
      questionText: '72 ÷ 8 = ?',
      options: ['7', '8', '9'],
      correctOptionIndex: 2,
    ),
    MathQuestion(
      questionText: '14 × 5 = ?',
      options: ['60', '70', '80'],
      correctOptionIndex: 1,
    ),
    MathQuestion(
      questionText: '15 + 6 × 2 = ?',
      options: ['27', '42', '32'],
      correctOptionIndex: 0,
    ),
    MathQuestion(
      questionText: '96 ÷ 12 = ?',
      options: ['6', '8', '10'],
      correctOptionIndex: 1,
    ),
    MathQuestion(
      questionText: '25 × 4 - 30 = ?',
      options: ['60', '70', '80'],
      correctOptionIndex: 1,
    ),
    MathQuestion(
      questionText: '81 ÷ 9 + 15 = ?',
      options: ['22', '24', '26'],
      correctOptionIndex: 1,
    ),
    MathQuestion(
      questionText: '18 × 3 = ?',
      options: ['48', '54', '60'],
      correctOptionIndex: 1,
    ),
  ];

  // Hard Questions Bank (Multi-step Arithmetic, Order of Operations, Mental Logic)
  static const List<MathQuestion> hardBank = [
    MathQuestion(
      questionText: '(24 + 16) ÷ 4 = ?',
      options: ['8', '10', '12'],
      correctOptionIndex: 1,
    ),
    MathQuestion(
      questionText: '18 × 12 - 50 = ?',
      options: ['156', '166', '176'],
      correctOptionIndex: 1,
    ),
    MathQuestion(
      questionText: '144 ÷ (6 × 2) = ?',
      options: ['10', '12', '14'],
      correctOptionIndex: 1,
    ),
    MathQuestion(
      questionText: '25% of 200 = ?',
      options: ['40', '50', '60'],
      correctOptionIndex: 1,
    ),
    MathQuestion(
      questionText: '15² - 25 = ?',
      options: ['200', '225', '250'],
      correctOptionIndex: 0,
    ),
    MathQuestion(
      questionText: '(45 - 15) × 3 = ?',
      options: ['80', '90', '100'],
      correctOptionIndex: 1,
    ),
    MathQuestion(
      questionText: '120 ÷ 5 + 16 = ?',
      options: ['38', '40', '42'],
      correctOptionIndex: 1,
    ),
  ];
}
