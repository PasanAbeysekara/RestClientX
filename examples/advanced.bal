// Copyright (c) 2026, Pasan Abeysekara. All rights reserved.

// Advanced example demonstrating all RestClientX features

import ballerina/io;
import ballerina/lang.runtime;
import pasanabeysekara/restclientx;

type Todo record {|
    int userId;
    int id;
    string title;
    boolean completed;
|};

type Comment record {|
    int postId;
    int id;
    string name;
    string email;
    string body;
|};

public function main() returns error? {
    io:println("=== Advanced RestClientX Examples ===\n");

    // Example 1: Multiple interceptors
    check multipleInterceptorsExample();
    io:println();

    // Example 2: Dynamic authentication
    check dynamicAuthExample();
    io:println();

    // Example 3: Custom error handling interceptor
    check errorHandlingInterceptorExample();
    io:println();

    // Example 4: Async requests with cancel token
    check asyncWithCancelExample();
    io:println();

    // Example 5: Chaining requests
    check chainingRequestsExample();
    io:println();
}

// Example 1: Using multiple interceptors in sequence
function multipleInterceptorsExample() returns error? {
    io:println("1. Multiple Interceptors:");

    // Request counter interceptor
    int requestCount = 0;
    restclientx:Interceptor counterInterceptor = {
        onRequest: function(restclientx:RequestOptions options) 
            returns restclientx:RequestOptions|restclientx:ClientError {
            requestCount += 1;
            io:println(string `  Request #${requestCount}`);
            return options;
        }
    };

    // Timing interceptor
    restclientx:Interceptor timingInterceptor = {
        onRequest: function(restclientx:RequestOptions options) 
            returns restclientx:RequestOptions|restclientx:ClientError {
            io:println(string `  Started request to: ${options.url}`);
            return options;
        },
        onResponse: function(restclientx:Response response) 
            returns restclientx:Response|restclientx:ClientError {
            io:println(string `  Completed with status: ${response.statusCode}`);
            return response;
        }
    };

    restclientx:Client client = check new({
        baseUrl: "https://jsonplaceholder.typicode.com",
        interceptors: [counterInterceptor, timingInterceptor]
    });

    _ = check client.get("/todos/1");
    _ = check client.get("/todos/2");
}

// Example 2: Dynamic authentication with token refresh
function dynamicAuthExample() returns error? {
    io:println("2. Dynamic Authentication:");

    // Simulated token that expires
    string currentToken = "token-v1";
    int tokenVersion = 1;

    // Dynamic token provider that refreshes token
    restclientx:TokenProvider dynamicProvider = function() returns string|error {
        tokenVersion += 1;
        currentToken = string `token-v${tokenVersion}`;
        io:println(string `  Refreshed token: ${currentToken}`);
        return currentToken;
    };

    restclientx:AuthInterceptor auth = new(dynamicProvider);

    restclientx:Client client = check new({
        baseUrl: "https://jsonplaceholder.typicode.com",
        interceptors: [auth.getInterceptor()]
    });

    _ = check client.get("/todos/1");
    _ = check client.get("/todos/2");
}

// Example 3: Custom error handling and retry interceptor
function errorHandlingInterceptorExample() returns error? {
    io:println("3. Error Handling Interceptor:");

    int retryCount = 0;
    final int maxRetries = 2;

    restclientx:Interceptor retryInterceptor = {
        onError: function(restclientx:ClientError err) returns restclientx:ClientError {
            if err.detail().errorType == restclientx:NETWORK_ERROR && retryCount < maxRetries {
                retryCount += 1;
                io:println(string `  Retry attempt ${retryCount} of ${maxRetries}`);
            } else {
                io:println(string `  Max retries reached or non-retryable error`);
            }
            return err;
        }
    };

    restclientx:Client client = check new({
        baseUrl: "https://jsonplaceholder.typicode.com",
        interceptors: [retryInterceptor]
    });

    // Try to access invalid endpoint (will fail)
    restclientx:Response|restclientx:ClientError result = client.get("/invalid-xyz");
    if result is restclientx:ClientError {
        io:println(string `  Final error: ${result.message()}`);
    }
}

// Example 4: Async requests with cancellation
function asyncWithCancelExample() returns error? {
    io:println("4. Async Request with Cancellation:");

    restclientx:Client client = check new({
        baseUrl: "https://jsonplaceholder.typicode.com",
        timeout: 60.0
    });

    restclientx:CancelToken token = restclientx:createCancelToken();

    // Start multiple async requests
    future<restclientx:Response|restclientx:ClientError> future1 = 
        start client.get("/todos/1", cancelToken = token);
    
    future<restclientx:Response|restclientx:ClientError> future2 = 
        start client.get("/todos/2", cancelToken = token);

    io:println("  Started 2 async requests");

    // Let them run for a moment
    runtime:sleep(0.5);

    // Check first request
    restclientx:Response|restclientx:ClientError result1 = wait future1;
    if result1 is restclientx:Response {
        io:println(string `  Request 1 completed: ${result1.statusCode}`);
    }

    // Wait for second
    restclientx:Response|restclientx:ClientError result2 = wait future2;
    if result2 is restclientx:Response {
        io:println(string `  Request 2 completed: ${result2.statusCode}`);
    }
}

// Example 5: Chaining requests (get todo, then get comments)
function chainingRequestsExample() returns error? {
    io:println("5. Chaining Requests:");

    restclientx:Client client = check new({
        baseUrl: "https://jsonplaceholder.typicode.com"
    });

    // First, get a todo item
    Todo todo = check client.getJson("/todos/1", Todo);
    io:println(string `  Todo: ${todo.title}`);
    io:println(string `  User ID: ${todo.userId}`);

    // Then, get comments for a post by that user
    int postId = todo.userId;
    string commentsUrl = string `/posts/${postId}/comments`;
    
    restclientx:Response commentsResponse = check client.get(commentsUrl);
    
    if commentsResponse.data is json {
        json comments = <json>commentsResponse.data;
        if comments is json[] {
            io:println(string `  Found ${comments.length()} comments`);
        }
    }

    // Create a new todo
    json newTodo = {
        "userId": todo.userId,
        "title": "New task created via RestClientX",
        "completed": false
    };

    restclientx:Response createResponse = check client.post("/todos", newTodo);
    io:println(string `  Created new todo: ${createResponse.statusCode}`);
}
