export default [{
  files: ['**/*.mjs'],
  ignores: ['dist/**', 'node_modules/**'],
  languageOptions: {
    ecmaVersion: 2024,
    sourceType: 'module',
    globals: { process: 'readonly', console: 'readonly', fetch: 'readonly', URL: 'readonly', setTimeout: 'readonly' },
  },
  rules: {
    'no-undef': 'error',
    'no-unused-vars': ['error', { argsIgnorePattern: '^_' }],
    'no-var': 'error',
    'prefer-const': 'error',
    eqeqeq: 'error',
    curly: 'error',
  },
}];
