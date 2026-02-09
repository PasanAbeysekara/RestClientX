# RestClientX Quick Reference

## Installation
```ballerina
import pasanabeysekara/restclientx;
```

## Basic Client Creation
```ballerina
restclientx:Client client = check new({
    baseUrl: "https://api.example.com",
    timeout: 30.0,
    defaultHeaders: {
        "Accept": "application/json"
    }
});
```

## HTTP Methods

### GET Request
```ballerina
// Simple GET
restclientx:Response response = check client.get("/users");

// With query params
restclientx:Response response = check client.get("/search", 
    queryParams = {"q": "test"});

// Typed response
type User record {| int id; string name; |};
User user = check client.getJson("/users/1", User);
```

### POST Request
```ballerina
// Simple POST
json data = {"name": "John", "email": "john@example.com"};
restclientx:Response response = check client.post("/users", data);

// Typed response
User user = check client.postJson("/users", data, User);
```

### PUT Request
```ballerina
json data = {"name": "Updated Name"};
restclientx:Response response = check client.put("/users/1", data);
```

### DELETE Request
```ballerina
restclientx:Response response = check client.delete("/users/1");
```

## Interceptors

### Log Interceptor
```ballerina
restclientx:LogInterceptor logger = new(
    logHeaders = true, 
    logBody = true
);

restclientx:Client client = check new({
    baseUrl: "https://api.example.com",
    interceptors: [logger.getInterceptor()]
});
```

### Auth Interceptor
```ballerina
// Static token
restclientx:TokenProvider provider = 
    restclientx:createStaticTokenProvider("my-token");

// Dynamic token
restclientx:TokenProvider provider = function() returns string|error {
    return fetchTokenFromSomewhere();
};

restclientx:AuthInterceptor auth = new(provider);

restclientx:Client client = check new({
    baseUrl: "https://api.example.com",
    interceptors: [auth.getInterceptor()]
});
```

### Custom Interceptor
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

## Cancel Tokens
```ballerina
restclientx:CancelToken token = restclientx:createCancelToken();

// Async request
future<restclientx:Response|restclientx:ClientError> futureResp = 
    start client.get("/slow", cancelToken = token);

// Cancel if needed
token.cancel();

// Wait for result
restclientx:Response|restclientx:ClientError resp = wait futureResp;
```

## Error Handling
```ballerina
restclientx:Response|restclientx:ClientError response = client.get("/api");

if response is restclientx:ClientError {
    match response.detail().errorType {
        restclientx:NETWORK_ERROR => {
            // Handle network error
        }
        restclientx:RESPONSE_ERROR => {
            int statusCode = response.detail().statusCode ?: 0;
            // Handle HTTP error
        }
        restclientx:DECODE_ERROR => {
            // Handle JSON decode error
        }
        restclientx:CANCEL_ERROR => {
            // Handle cancelled request
        }
        restclientx:TIMEOUT_ERROR => {
            // Handle timeout
        }
    }
}
```

## Response Object
```ballerina
type Response record {|
    int statusCode;           // HTTP status code
    map<string[]> headers;    // Response headers
    string body;              // Raw response body
    json? data;               // Parsed JSON (if applicable)
|};

// Access response data
restclientx:Response response = check client.get("/api");
io:println(response.statusCode);
io:println(response.headers["Content-Type"]);
io:println(response.body);
if response.data is json {
    io:println(response.data);
}
```

## Client Options
```ballerina
type ClientOptions record {|
    string baseUrl = "";                    // Base URL for requests
    map<string> defaultHeaders = {};        // Default headers
    decimal timeout = 30.0;                 // Timeout in seconds
    Interceptor[] interceptors = [];        // List of interceptors
|};
```

## Complete Example
```ballerina
import pasanabeysekara/restclientx;
import ballerina/io;

type User record {|
    int id;
    string name;
    string email;
|};

public function main() returns error? {
    // Setup with interceptors
    restclientx:LogInterceptor logger = new();
    restclientx:TokenProvider tokenProvider = 
        restclientx:createStaticTokenProvider("secret-token");
    restclientx:AuthInterceptor auth = new(tokenProvider);

    restclientx:Client client = check new({
        baseUrl: "https://jsonplaceholder.typicode.com",
        timeout: 30.0,
        defaultHeaders: {
            "Accept": "application/json"
        },
        interceptors: [
            logger.getInterceptor(),
            auth.getInterceptor()
        ]
    });

    // Get typed data
    User user = check client.getJson("/users/1", User);
    io:println(string `User: ${user.name}`);

    // Create new user
    json newUser = {
        "name": "Jane Doe",
        "email": "jane@example.com"
    };
    restclientx:Response response = check client.post("/users", newUser);
    io:println(string `Created: ${response.statusCode}`);
}
```

## Error Types
- `NETWORK_ERROR` - Connection or network issues
- `RESPONSE_ERROR` - Non-2xx HTTP responses
- `DECODE_ERROR` - JSON parsing failures
- `CANCEL_ERROR` - Request was cancelled
- `TIMEOUT_ERROR` - Request timeout

## Tips
- Use typed responses (`getJson`, `postJson`) for type safety
- Chain interceptors for complex request/response processing
- Use cancel tokens for long-running requests
- Handle errors explicitly for robust applications
- Set appropriate timeouts for your use case
