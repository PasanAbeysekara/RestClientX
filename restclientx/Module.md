## Overview

RestClientX is a powerful HTTP client library for Ballerina, inspired by the Dio HTTP client from Dart/Flutter. It provides a clean, intuitive API for making HTTP requests with support for interceptors, automatic JSON encoding/decoding, cancellation tokens, and more.

## Features

- **Simple API**: Easy-to-use methods for GET, POST, PUT, and DELETE requests
- **Client Options**: Configure base URL, default headers, and timeouts
- **Interceptors**: Hook into the request/response lifecycle with onRequest, onResponse, and onError interceptors
- **Built-in Interceptors**: LogInterceptor for logging and AuthInterceptor for authentication
- **JSON Support**: Automatic JSON encoding for request bodies and decoding for responses
- **Typed Responses**: Parse JSON responses directly to Ballerina records
- **Cancel Tokens**: Cancel in-flight requests using CancelToken
- **Error Handling**: Comprehensive error types for network, response, and decode errors

## Quick Start

### Basic Usage

```ballerina
import pasanabeysekara/restclientx;

public function main() returns error? {
    // Create a client
    restclientx:Client client = check new({
        baseUrl: "https://api.example.com"
    });

    // Make a GET request
    restclientx:Response response = check client->get("/users");
    io:println(response.data);
}
```

### With Options

```ballerina
import pasanabeysekara/restclientx;

public function main() returns error? {
    restclientx:ClientOptions options = {
        baseUrl: "https://api.example.com",
        timeout: 60.0,
        defaultHeaders: {
            "Accept": "application/json",
            "User-Agent": "RestClientX/1.0"
        }
    };

    restclientx:Client client = check new(options);
    restclientx:Response response = check client->get("/users");
}
```

### POST with JSON

```ballerina
import pasanabeysekara/restclientx;

public function main() returns error? {
    restclientx:Client client = check new({
        baseUrl: "https://api.example.com"
    });

    json payload = {
        "name": "John Doe",
        "email": "john@example.com"
    };

    restclientx:Response response = check client->post("/users", payload);
    io:println(response.statusCode);
}
```

## Interceptors

### Using LogInterceptor

```ballerina
import pasanabeysekara/restclientx;

public function main() returns error? {
    restclientx:LogInterceptor logInterceptor = new(logHeaders = true, logBody = true);

    restclientx:ClientOptions options = {
        baseUrl: "https://api.example.com",
        interceptors: [logInterceptor.getInterceptor()]
    };

    restclientx:Client client = check new(options);
    restclientx:Response response = check client->get("/users");
}
```

### Using AuthInterceptor

```ballerina
import pasanabeysekara/restclientx;

public function main() returns error? {
    restclientx:TokenProvider tokenProvider = restclientx:createStaticTokenProvider("my-secret-token");
    restclientx:AuthInterceptor authInterceptor = new(tokenProvider);

    restclientx:ClientOptions options = {
        baseUrl: "https://api.example.com",
        interceptors: [authInterceptor.getInterceptor()]
    };

    restclientx:Client client = check new(options);
    restclientx:Response response = check client->get("/protected");
}
```

### Custom Interceptor

```ballerina
import pasanabeysekara/restclientx;

public function main() returns error? {
    restclientx:Interceptor customInterceptor = {
        onRequest: function(restclientx:RequestOptions options) returns restclientx:RequestOptions|restclientx:ClientError {
            // Modify request
            map<string> newHeaders = options.headers.clone();
            newHeaders["X-Custom-Header"] = "CustomValue";
            return {
                ...options,
                headers: newHeaders
            };
        },
        onResponse: function(restclientx:Response response) returns restclientx:Response|restclientx:ClientError {
            // Process response
            io:println("Received status: ", response.statusCode);
            return response;
        },
        onError: function(restclientx:ClientError err) returns restclientx:ClientError {
            // Handle error
            io:println("Error occurred: ", err.message());
            return err;
        }
    };

    restclientx:ClientOptions options = {
        baseUrl: "https://api.example.com",
        interceptors: [customInterceptor]
    };

    restclientx:Client client = check new(options);
}
```

## Cancel Tokens

```ballerina
import pasanabeysekara/restclientx;

public function main() returns error? {
    restclientx:Client client = check new({
        baseUrl: "https://api.example.com"
    });

    restclientx:CancelToken cancelToken = restclientx:createCancelToken();

    // Start async request
    future<restclientx:Response|restclientx:ClientError> futureResponse = start client->get("/slow-endpoint", cancelToken = cancelToken);

    // Cancel after 1 second
    runtime:sleep(1);
    cancelToken.cancel();

    restclientx:Response|restclientx:ClientError response = wait futureResponse;
    if response is restclientx:ClientError {
        io:println("Request cancelled: ", response.message());
    }
}
```

## Typed JSON Responses

```ballerina
import pasanabeysekara/restclientx;

type User record {|
    int id;
    string name;
    string email;
|};

public function main() returns error? {
    restclientx:Client client = check new({
        baseUrl: "https://api.example.com"
    });

    User user = check client->getJson("/users/1", User);
    io:println(user.name);
}
```

## Error Handling

```ballerina
import pasanabeysekara/restclientx;

public function main() {
    restclientx:Client|error clientResult = new({
        baseUrl: "https://api.example.com"
    });

    if clientResult is error {
        io:println("Failed to create client: ", clientResult.message());
        return;
    }

    restclientx:Client client = clientResult;
    restclientx:Response|restclientx:ClientError response = client->get("/users");

    if response is restclientx:ClientError {
        match response.detail().errorType {
            restclientx:NETWORK_ERROR => {
                io:println("Network error: ", response.message());
            }
            restclientx:RESPONSE_ERROR => {
                io:println("HTTP error: ", response.detail().statusCode);
            }
            restclientx:DECODE_ERROR => {
                io:println("Failed to decode response: ", response.message());
            }
            _ => {
                io:println("Error: ", response.message());
            }
        }
        return;
    }

    io:println("Success: ", response.statusCode);
}
```
