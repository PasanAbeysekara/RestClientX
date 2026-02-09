# RestClientX - Dio-like HTTP Client for Ballerina

RestClientX is a powerful and flexible HTTP client library for Ballerina, inspired by the popular Dio HTTP client from Dart/Flutter.

## Installation

Add the dependency to your `Ballerina.toml`:

```toml
[[dependency]]
org = "pasanabeysekara"
name = "restclientx"
version = "0.1.0"
```

Or import directly:

```ballerina
import pasanabeysekara/restclientx;
```

## Key Features

- **Simple and Intuitive API** - Clean methods for GET, POST, PUT, DELETE
- **Base URL Support** - Set a base URL for all requests
- **Default Headers** - Configure headers that apply to all requests
- **Timeout Configuration** - Set request timeouts
- **Interceptors** - Hook into request/response lifecycle
- **Automatic JSON Handling** - Encode request bodies and decode responses automatically
- **Typed Responses** - Parse JSON directly to Ballerina records
- **LogInterceptor** - Built-in logging for requests and responses
- **AuthInterceptor** - Easy authentication with token providers
- **Cancel Tokens** - Cancel in-flight requests
- **Comprehensive Error Handling** - Detailed error types for different scenarios

## Quick Example

```ballerina
import pasanabeysekara/restclientx;
import ballerina/io;

type User record {|
    int id;
    string name;
    string email;
|};

public function main() returns error? {
    // Create client with options
    restclientx:Client client = check new({
        baseUrl: "https://jsonplaceholder.typicode.com",
        timeout: 30.0,
        defaultHeaders: {
            "Accept": "application/json"
        }
    });

    // Fetch a user
    User user = check client->getJson("/users/1", User);
    io:println(string `User: ${user.name} (${user.email})`);

    // Create a new user
    json newUser = {
        "name": "Jane Doe",
        "email": "jane@example.com"
    };
    
    restclientx:Response response = check client->post("/users", newUser);
    io:println(string `Created with status: ${response.statusCode}`);
}
```

## Documentation

See [Module.md](Module.md) for detailed documentation and more examples.

## License

This project is licensed under the MIT License.
