// Copyright (c) 2026, Pasan Abeysekara. All rights reserved.

// ClientOptions configuration for RestClient
public type ClientOptions record {|
    // Base URL for all requests
    string baseUrl = "";
    // Default headers to include in all requests
    map<string> defaultHeaders = {};
    // Request timeout in seconds (0 means no timeout)
    decimal timeout = 30.0;
    // List of interceptors to apply
    Interceptor[] interceptors = [];
|};

// Response wrapper for HTTP responses
public type Response record {|
    // HTTP status code
    int statusCode;
    // Response headers
    map<string[]> headers;
    // Response body as string
    string body;
    // Parsed JSON data (if applicable)
    json? data = ();
|};

// Generic response with type parameter
public type ResponseT record {|
    *Response;
|};

// Request interceptor function type
public type RequestInterceptor function (RequestOptions options) returns RequestOptions|ClientError;

// Response interceptor function type
public type ResponseInterceptor function (Response response) returns Response|ClientError;

// Error interceptor function type
public type ErrorInterceptor function (ClientError err) returns ClientError;

// Interceptor interface
public type Interceptor record {|
    RequestInterceptor? onRequest = ();
    ResponseInterceptor? onResponse = ();
    ErrorInterceptor? onError = ();
|};

// Request options for individual requests
public type RequestOptions record {|
    string url;
    string method = "GET";
    map<string> headers = {};
    json|string? body = ();
    map<string> queryParams = {};
    decimal? timeout = ();
    CancelToken? cancelToken = ();
|};

// CancelToken for request cancellation
public class CancelToken {
    private boolean cancelled = false;

    public function cancel() {
        self.cancelled = true;
    }

    public function isCancelled() returns boolean {
        return self.cancelled;
    }
}

// Client error types
public enum ErrorType {
    NETWORK_ERROR,
    RESPONSE_ERROR,
    DECODE_ERROR,
    CANCEL_ERROR,
    TIMEOUT_ERROR
}

// ClientError definition
public type ClientError distinct error<record {|
    ErrorType errorType;
    int? statusCode = ();
    string? responseBody = ();
|}>;

// Create a new CancelToken
public function createCancelToken() returns CancelToken {
    return new CancelToken();
}
