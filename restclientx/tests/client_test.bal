// Copyright (c) 2026, Pasan Abeysekara. All rights reserved.

import ballerina/http;
import ballerina/test;

// Mock server configuration
listener http:Listener mockListener = new (9090);

// Test record types
type TestUser record {|
    int id;
    string name;
    string email;
|};

type TestPost record {|
    int id;
    string title;
    string body;
|};

// Mock HTTP service for testing
service /api on mockListener {

    // GET endpoint
    resource function get users/[int id]() returns json {
        return {
            "id": id,
            "name": "Test User",
            "email": "test@example.com"
        };
    }

    // GET endpoint with query params
    resource function get search(string q) returns json {
        return {
            "query": q,
            "results": ["item1", "item2"]
        };
    }

    // POST endpoint
    resource function post users(@http:Payload json payload) returns http:Created|error {
        http:Created created = {
            body: {
                "id": 123,
                "name": check payload.name,
                "email": check payload.email
            }
        };
        return created;
    }

    // PUT endpoint
    resource function put users/[int id](@http:Payload json payload) returns json|error {
        return {
            "id": id,
            "name": check payload.name,
            "email": check payload.email
        };
    }

    // DELETE endpoint
    resource function delete users/[int id]() returns http:NoContent {
        return {};
    }

    // Endpoint that returns error
    resource function get 'error() returns http:InternalServerError {
        return {
            body: {"error": "Internal server error"}
        };
    }

    // Endpoint for auth testing
    resource function get protected(@http:Header string? Authorization) returns json|http:Unauthorized {
        if Authorization is () || Authorization != "Bearer test-token" {
            return <http:Unauthorized>{
                body: {"error": "Unauthorized"}
            };
        }
        return {"message": "Access granted"};
    }
}

// Test basic client creation
@test:Config {}
function testClientCreation() returns error? {
    ClientOptions options = {
        baseUrl: "http://localhost:9090",
        timeout: 30.0
    };

    Client _ = check new (options);
    test:assertTrue(true, "Client created successfully");
}

// Test GET request
@test:Config {}
function testGetRequest() returns error? {
    Client restClient = check new ({
        baseUrl: "http://localhost:9090"
    });

    Response response = check restClient.get("/api/users/1");
    test:assertEquals(response.statusCode, 200, "Status code should be 200");
    test:assertNotEquals(response.data, (), "Response should have JSON data");
}

// Test GET with typed response
@test:Config {}
function testGetTypedResponse() returns error? {
    Client restClient = check new ({
        baseUrl: "http://localhost:9090"
    });

    record {} result = check restClient.getJson("/api/users/1", TestUser);
    TestUser user = <TestUser>result;
    test:assertEquals(user.name, "Test User", "User name should match");
    test:assertEquals(user.email, "test@example.com", "User email should match");
}

// Test POST request
@test:Config {}
function testPostRequest() returns error? {
    Client restClient = check new ({
        baseUrl: "http://localhost:9090"
    });

    json payload = {
        "name": "New User",
        "email": "newuser@example.com"
    };

    Response response = check restClient.post("/api/users", payload);
    test:assertEquals(response.statusCode, 201, "Status code should be 201");
}

// Test PUT request
@test:Config {}
function testPutRequest() returns error? {
    Client restClient = check new ({
        baseUrl: "http://localhost:9090"
    });

    json payload = {
        "name": "Updated User",
        "email": "updated@example.com"
    };

    Response response = check restClient.put("/api/users/1", payload);
    test:assertEquals(response.statusCode, 200, "Status code should be 200");
}

// Test DELETE request
@test:Config {}
function testDeleteRequest() returns error? {
    Client restClient = check new ({
        baseUrl: "http://localhost:9090"
    });

    Response response = check restClient.delete("/api/users/1");
    test:assertEquals(response.statusCode, 204, "Status code should be 204");
}

// Test default headers
@test:Config {}
function testDefaultHeaders() returns error? {
    Client restClient = check new ({
        baseUrl: "http://localhost:9090",
        defaultHeaders: {
            "X-Custom-Header": "CustomValue"
        }
    });

    Response response = check restClient.get("/api/users/1");
    test:assertEquals(response.statusCode, 200, "Request should succeed");
}

// Test query parameters
@test:Config {}
function testQueryParameters() returns error? {
    Client restClient = check new ({
        baseUrl: "http://localhost:9090"
    });

    Response response = check restClient.get("/api/search", queryParams = {"q": "test"});
    test:assertEquals(response.statusCode, 200, "Status code should be 200");

    json data = <json>response.data;
    test:assertEquals(data.query, "test", "Query param should be passed");
}

// Test error handling - non-2xx response
@test:Config {}
function testNon2xxResponse() returns error? {
    Client restClient = check new ({
        baseUrl: "http://localhost:9090"
    });

    Response|ClientError response = restClient.get("/api/error");
    test:assertTrue(response is ClientError, "Should return ClientError for 5xx");

    if response is ClientError {
        test:assertEquals(response.detail().errorType, RESPONSE_ERROR, "Error type should be RESPONSE_ERROR");
        test:assertEquals(response.detail().statusCode, 500, "Status code should be 500");
    }
}

// Test CancelToken creation
@test:Config {}
function testCancelToken() returns error? {
    CancelToken token = createCancelToken();
    test:assertFalse(token.isCancelled(), "Token should not be cancelled initially");

    token.cancel();
    test:assertTrue(token.isCancelled(), "Token should be cancelled after calling cancel()");
}

// Test request with CancelToken
@test:Config {}
function testCancelledRequest() returns error? {
    Client restClient = check new ({
        baseUrl: "http://localhost:9090"
    });

    CancelToken token = createCancelToken();
    token.cancel();

    Response|ClientError response = restClient.get("/api/users/1", cancelToken = token);
    test:assertTrue(response is ClientError, "Cancelled request should return error");

    if response is ClientError {
        test:assertEquals(response.detail().errorType, CANCEL_ERROR, "Error type should be CANCEL_ERROR");
    }
}

// Test LogInterceptor
@test:Config {}
function testLogInterceptor() returns error? {
    LogInterceptor logInterceptor = new (logHeaders = false, logBody = false);

    Client restClient = check new ({
        baseUrl: "http://localhost:9090",
        interceptors: [logInterceptor.getInterceptor()]
    });

    Response response = check restClient.get("/api/users/1");
    test:assertEquals(response.statusCode, 200, "Request with log interceptor should succeed");
}

// Test AuthInterceptor
@test:Config {}
function testAuthInterceptor() returns error? {
    TokenProvider tokenProvider = createStaticTokenProvider("test-token");
    AuthInterceptor authInterceptor = new (tokenProvider);

    Client restClient = check new ({
        baseUrl: "http://localhost:9090",
        interceptors: [authInterceptor.getInterceptor()]
    });

    Response response = check restClient.get("/api/protected");
    test:assertEquals(response.statusCode, 200, "Authenticated request should succeed");
}

// Test AuthInterceptor without token
@test:Config {}
function testAuthInterceptorUnauthorized() returns error? {
    TokenProvider tokenProvider = createStaticTokenProvider("wrong-token");
    AuthInterceptor authInterceptor = new (tokenProvider);

    Client restClient = check new ({
        baseUrl: "http://localhost:9090",
        interceptors: [authInterceptor.getInterceptor()]
    });

    Response|ClientError response = restClient.get("/api/protected");
    test:assertTrue(response is ClientError, "Should return error for unauthorized");

    if response is ClientError {
        test:assertEquals(response.detail().statusCode, 401, "Status code should be 401");
    }
}

// Test custom interceptor
@test:Config {}
function testCustomInterceptor() returns error? {
    Interceptor customInterceptor = {
        onRequest: function(RequestOptions options) returns RequestOptions|ClientError {
            map<string> newHeaders = options.headers.clone();
            newHeaders["X-Test"] = "TestValue";
            return {
                url: options.url,
                method: options.method,
                headers: newHeaders,
                body: options.body,
                queryParams: options.queryParams,
                timeout: options.timeout,
                cancelToken: options.cancelToken
            };
        }
    };

    Client restClient = check new ({
        baseUrl: "http://localhost:9090",
        interceptors: [customInterceptor]
    });

    Response response = check restClient.get("/api/users/1");
    test:assertEquals(response.statusCode, 200, "Request with custom interceptor should succeed");
}

// Test postJson with typed response
@test:Config {}
function testPostJsonTyped() returns error? {
    Client restClient = check new ({
        baseUrl: "http://localhost:9090"
    });

    json payload = {
        "name": "Posted User",
        "email": "posted@example.com"
    };

    record {} result = check restClient.postJson("/api/users", payload, TestUser);
    TestUser user = <TestUser>result;
    test:assertEquals(user.name, "Posted User", "Posted user name should match");
}
