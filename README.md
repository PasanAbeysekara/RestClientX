# RestClientX - Dio-like HTTP Client for Ballerina

A powerful, flexible HTTP client library for Ballerina inspired by the popular Dio HTTP client from Dart/Flutter.

## Overview

RestClientX provides a clean, intuitive API for making HTTP requests in Ballerina with support for:

- ✅ **Simple HTTP Methods** - GET, POST, PUT, DELETE
- ✅ **Client Configuration** - Base URL, default headers, timeout
- ✅ **Interceptors** - onRequest, onResponse, onError hooks
- ✅ **Built-in Interceptors** - LogInterceptor, AuthInterceptor
- ✅ **Automatic JSON Handling** - Encode requests, decode responses
- ✅ **Typed Responses** - Parse JSON to Ballerina records
- ✅ **Cancel Tokens** - Cancel in-flight requests
- ✅ **Error Handling** - Network, response, and decode errors

## Quick Start

### Installation

```bash
cd restclientx
bal build
```

### Basic Usage

```ballerina
import pasanabeysekara/restclientx;
import ballerina/io;

public function main() returns error? {
    // Create a client
    restclientx:Client client = check new({
        baseUrl: "https://jsonplaceholder.typicode.com",
        timeout: 30.0
    });

    // Make a GET request
    restclientx:Response response = check client.get("/users/1");
    io:println(response.data);

    // POST with JSON
    json newUser = {
        "name": "John Doe",
        "email": "john@example.com"
    };
    restclientx:Response postResponse = check client.post("/users", newUser);
    io:println(string `Status: ${postResponse.statusCode}`);
}
```

### Typed Responses

```ballerina
type User record {|
    int id;
    string name;
    string email;
|};

public function main() returns error? {
    restclientx:Client client = check new({
        baseUrl: "https://jsonplaceholder.typicode.com"
    });

    // Get typed response
    User user = check client.getJson("/users/1", User);
    io:println(string `User: ${user.name}`);
}
```

### Using Interceptors

```ballerina
public function main() returns error? {
    // Log interceptor
    restclientx:LogInterceptor logger = new();
    
    // Auth interceptor
    restclientx:TokenProvider tokenProvider = 
        restclientx:createStaticTokenProvider("my-secret-token");
    restclientx:AuthInterceptor auth = new(tokenProvider);

    restclientx:Client client = check new({
        baseUrl: "https://api.example.com",
        interceptors: [
            logger.getInterceptor(),
            auth.getInterceptor()
        ]
    });

    restclientx:Response response = check client.get("/protected");
}
```

### Cancel Tokens

```ballerina
public function main() returns error? {
    restclientx:Client client = check new({
        baseUrl: "https://api.example.com"
    });

    restclientx:CancelToken token = restclientx:createCancelToken();

    // Start async request
    future<restclientx:Response|restclientx:ClientError> futureResp = 
        start client.get("/slow", cancelToken = token);

    // Cancel if needed
    token.cancel();

    restclientx:Response|restclientx:ClientError response = wait futureResp;
}
```

## Features

### Client Options

Configure your client with:
- `baseUrl` - Base URL for all requests
- `defaultHeaders` - Headers included in every request
- `timeout` - Request timeout in seconds
- `interceptors` - List of request/response interceptors

### HTTP Methods

- `get(path, headers, queryParams, cancelToken)` - GET request
- `post(path, body, headers, cancelToken)` - POST request
- `put(path, body, headers, cancelToken)` - PUT request
- `delete(path, headers, cancelToken)` - DELETE request
- `getJson(path, targetType, headers, queryParams)` - GET with typed JSON response
- `postJson(path, body, targetType, headers)` - POST with typed JSON response

### Interceptors

**LogInterceptor** - Logs all requests and responses:
```ballerina
restclientx:LogInterceptor logger = new(logHeaders = true, logBody = true);
```

**AuthInterceptor** - Adds authentication headers:
```ballerina
restclientx:TokenProvider provider = restclientx:createStaticTokenProvider("token");
restclientx:AuthInterceptor auth = new(provider);
```

**Custom Interceptors** - Create your own:
```ballerina
restclientx:Interceptor custom = {
    onRequest: function(restclientx:RequestOptions opts) 
        returns restclientx:RequestOptions|restclientx:ClientError {
        // Modify request
        return opts;
    },
    onResponse: function(restclientx:Response resp) 
        returns restclientx:Response|restclientx:ClientError {
        // Process response
        return resp;
    },
    onError: function(restclientx:ClientError err) 
        returns restclientx:ClientError {
        // Handle error
        return err;
    }
};
```

### Error Handling

RestClientX provides detailed error types:
- `NETWORK_ERROR` - Connection or network issues
- `RESPONSE_ERROR` - Non-2xx HTTP responses
- `DECODE_ERROR` - JSON parsing failures
- `CANCEL_ERROR` - Request was cancelled
- `TIMEOUT_ERROR` - Request timeout

```ballerina
restclientx:Response|restclientx:ClientError response = client.get("/users");
if response is restclientx:ClientError {
    match response.detail().errorType {
        restclientx:NETWORK_ERROR => io:println("Network error"),
        restclientx:RESPONSE_ERROR => io:println("HTTP error: " + 
            response.detail().statusCode.toString()),
        _ => io:println("Error: " + response.message())
    }
}
```

## Testing

Run tests:
```bash
cd restclientx
bal test
```

## Publishing to Ballerina Central

To publish this package to Ballerina Central:

1. Update `Ballerina.toml` with your organization name
2. Build the package: `bal build`
3. Pack the package: `bal pack`
4. Push to Central: `bal push`

## Documentation

See [restclientx/Module.md](restclientx/Module.md) for detailed API documentation.

## License

MIT License

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.
