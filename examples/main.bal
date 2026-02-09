// Copyright (c) 2026, Pasan Abeysekara. All rights reserved.

// Example usage of RestClientX

import ballerina/io;
import pasanabeysekara/restclientx;

type User record {|
    int id;
    string name;
    string email;
    string username?;
    string phone?;
|};

type Post record {|
    int userId;
    int id;
    string title;
    string body;
|};

public function main() returns error? {
    io:println("=== RestClientX Examples ===\n");

    // Example 1: Basic GET request
    io:println("1. Basic GET Request:");
    check basicGetExample();
    io:println();

    // Example 2: GET with typed response
    io:println("2. GET with Typed Response:");
    check typedGetExample();
    io:println();

    // Example 3: POST request
    io:println("3. POST Request:");
    check postExample();
    io:println();

    // Example 4: Using interceptors
    io:println("4. Using Interceptors:");
    check interceptorExample();
    io:println();

    // Example 5: Error handling
    io:println("5. Error Handling:");
    check errorHandlingExample();
    io:println();

    // Example 6: Cancel token
    io:println("6. Cancel Token:");
    check cancelTokenExample();
    io:println();
}

function basicGetExample() returns error? {
    restclientx:Client client = check new({
        baseUrl: "https://jsonplaceholder.typicode.com"
    });

    restclientx:Response response = check client.get("/users/1");
    io:println(string `Status: ${response.statusCode}`);
    io:println(string `Data: ${response.data.toString()}`);
}

function typedGetExample() returns error? {
    restclientx:Client client = check new({
        baseUrl: "https://jsonplaceholder.typicode.com"
    });

    User user = check client.getJson("/users/1", User);
    io:println(string `User: ${user.name} (${user.email})`);
}

function postExample() returns error? {
    restclientx:Client client = check new({
        baseUrl: "https://jsonplaceholder.typicode.com"
    });

    json payload = {
        "title": "New Post",
        "body": "This is a new post",
        "userId": 1
    };

    Post post = check client.postJson("/posts", payload, Post);
    io:println(string `Created post with ID: ${post.id}`);
}

function interceptorExample() returns error? {
    // Create a log interceptor
    restclientx:LogInterceptor logger = new(logHeaders = false, logBody = false);

    // Create a custom interceptor
    restclientx:Interceptor customInterceptor = {
        onRequest: function(restclientx:RequestOptions options) 
            returns restclientx:RequestOptions|restclientx:ClientError {
            io:println("Custom interceptor: Processing request...");
            return options;
        },
        onResponse: function(restclientx:Response response) 
            returns restclientx:Response|restclientx:ClientError {
            io:println(string `Custom interceptor: Got response with status ${response.statusCode}`);
            return response;
        }
    };

    restclientx:Client client = check new({
        baseUrl: "https://jsonplaceholder.typicode.com",
        interceptors: [
            logger.getInterceptor(),
            customInterceptor
        ]
    });

    restclientx:Response response = check client.get("/users/1");
    io:println(string `Final status: ${response.statusCode}`);
}

function errorHandlingExample() returns error? {
    restclientx:Client client = check new({
        baseUrl: "https://jsonplaceholder.typicode.com"
    });

    // Try to access a non-existent resource
    restclientx:Response|restclientx:ClientError response = client.get("/invalid-endpoint-xyz");
    
    if response is restclientx:ClientError {
        match response.detail().errorType {
            restclientx:NETWORK_ERROR => {
                io:println("Network error occurred");
            }
            restclientx:RESPONSE_ERROR => {
                io:println(string `HTTP error: ${response.detail().statusCode}`);
            }
            restclientx:DECODE_ERROR => {
                io:println("Failed to decode response");
            }
            _ => {
                io:println(string `Error: ${response.message()}`);
            }
        }
    } else {
        io:println(string `Success: ${response.statusCode}`);
    }
}

function cancelTokenExample() returns error? {
    restclientx:Client client = check new({
        baseUrl: "https://jsonplaceholder.typicode.com"
    });

    restclientx:CancelToken token = restclientx:createCancelToken();
    
    io:println("Token created (not cancelled)");
    io:println(string `Token cancelled? ${token.isCancelled()}`);
    
    // Cancel the token
    token.cancel();
    io:println(string `Token cancelled? ${token.isCancelled()}`);
    
    // Try to make a request with cancelled token
    restclientx:Response|restclientx:ClientError response = client.get("/users/1", cancelToken = token);
    
    if response is restclientx:ClientError {
        io:println(string `Error: ${response.message()}`);
    }
}
