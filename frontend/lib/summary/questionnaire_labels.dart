// Answer labels for each Q-CHAT-10 question, matching Amna's questionnaire.
const _frequency = {
  'A': 'Many times a day',
  'B': 'A few times a day',
  'C': 'A few times a week',
  'D': 'Less than once a week',
  'E': 'Never',
};

const Map<String, Map<String, String>> questionAnswerLabels = {
  'Q1': {
    'A': 'Always',
    'B': 'Usually',
    'C': 'Sometimes',
    'D': 'Rarely',
    'E': 'Never',
  },
  'Q2': {
    'A': 'Very easy',
    'B': 'Quite easy',
    'C': 'Quite difficult',
    'D': 'Very difficult',
    'E': 'Impossible',
  },
  'Q3': _frequency,
  'Q4': _frequency,
  'Q5': _frequency,
  'Q6': _frequency,
  'Q7': {
    'A': 'Always',
    'B': 'Usually',
    'C': 'Sometimes',
    'D': 'Rarely',
    'E': 'Never',
  },
  'Q8': {
    'A': 'Very typical',
    'B': 'Quite typical',
    'C': 'Slightly unusual',
    'D': 'Very unusual',
    'E': "My child doesn't speak",
  },
  'Q9': _frequency,
  'Q10': _frequency,
};

// Groups for the summary screen, as agreed with Roshaan.
const Map<String, List<String>> questionGroups = {
  'Communication': ['Q3', 'Q8', 'Q9'],
  'Social interaction': ['Q1', 'Q2', 'Q4', 'Q5', 'Q6', 'Q7'],
  'Behaviour': ['Q10'],
};
