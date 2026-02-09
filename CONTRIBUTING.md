# Contributing to RestClientX

Thank you for your interest in contributing to RestClientX! This document provides guidelines and instructions for contributing.

## Code of Conduct

- Be respectful and inclusive
- Welcome newcomers and help them get started
- Focus on constructive feedback
- Respect differing viewpoints and experiences

## How to Contribute

### Reporting Bugs

Before reporting a bug:
1. Check if the bug has already been reported in Issues
2. Verify the bug exists in the latest version
3. Collect relevant information (Ballerina version, OS, error messages)

When reporting a bug, include:
- Clear, descriptive title
- Steps to reproduce
- Expected behavior
- Actual behavior
- Code samples if applicable
- Environment details

### Suggesting Features

Feature suggestions are welcome! Please:
1. Check if the feature has been suggested already
2. Clearly describe the feature and its use case
3. Explain why it would be useful to most users
4. Provide examples of how it would work

### Pull Requests

1. **Fork the repository** and create a branch from `main`

2. **Make your changes**:
   - Follow the existing code style
   - Add tests for new functionality
   - Update documentation as needed
   - Ensure all tests pass

3. **Commit your changes**:
   - Use clear, descriptive commit messages
   - Reference related issues (e.g., "Fixes #123")

4. **Submit the pull request**:
   - Provide a clear description of the changes
   - Link to related issues
   - Ensure CI passes

## Development Setup

1. Install Ballerina Swan Lake (2201.10.2+)
2. Clone the repository
3. Navigate to the package directory: `cd restclientx`
4. Build: `bal build`
5. Run tests: `bal test`

## Code Style

- Follow Ballerina naming conventions
- Use meaningful variable and function names
- Add comments for complex logic
- Keep functions focused and small
- Use type annotations

## Testing

- Write tests for all new features
- Ensure existing tests still pass
- Aim for high test coverage
- Include both positive and negative test cases

Example test structure:
```ballerina
@test:Config {}
function testFeatureName() returns error? {
    // Arrange
    // ... setup
    
    // Act
    // ... execute
    
    // Assert
    test:assertEquals(actual, expected, "Description");
}
```

## Documentation

When adding features:
- Update Module.md with API documentation
- Add usage examples
- Update README.md if needed
- Include code comments for complex logic

## Project Structure

```
restclientx/
├── Ballerina.toml         # Package configuration
├── Package.md             # Package overview
├── Module.md              # API documentation
├── types.bal              # Type definitions
├── client.bal             # Main client implementation
├── auth_interceptor.bal   # Authentication interceptor
├── log_interceptor.bal    # Logging interceptor
└── tests/
    └── client_test.bal    # Test suite
```

## Release Process

1. Update version in Ballerina.toml
2. Update CHANGELOG.md (if exists)
3. Run full test suite
4. Create release PR
5. After merge, tag release
6. Publish to Ballerina Central

## Questions?

Feel free to open an issue for questions or join the discussion in existing issues and PRs.

## License

By contributing, you agree that your contributions will be licensed under the same license as the project (MIT License).
