// Copyright (c) 2026, Pasan Abeysekara. All rights reserved.

import ballerina/log;
import ballerina/time;

// LogInterceptor logs all requests and responses
public isolated class LogInterceptor {
    private final boolean logHeaders;
    private final boolean logBody;

    public isolated function init(boolean logHeaders = true, boolean logBody = true) {
        self.logHeaders = logHeaders;
        self.logBody = logBody;
    }

    // Get the interceptor record
    public isolated function getInterceptor() returns Interceptor {
        return {
            onRequest: function(RequestOptions options) returns RequestOptions|ClientError {
                return self.onRequest(options);
            },
            onResponse: function(Response response) returns Response|ClientError {
                return self.onResponse(response);
            },
            onError: function(ClientError err) returns ClientError {
                return self.onError(err);
            }
        };
    }

    private isolated function onRequest(RequestOptions options) returns RequestOptions {
        string timestamp = time:utcToString(time:utcNow());
        log:printInfo(string `[${timestamp}] --> ${options.method} ${options.url}`);

        if self.logHeaders && options.headers.length() > 0 {
            log:printInfo("Request Headers: " + options.headers.toString());
        }

        if self.logBody && options.body != () {
            anydata bodyValue = <anydata>options.body;
            log:printInfo("Request Body: " + bodyValue.toString());
        }

        return options;
    }

    private isolated function onResponse(Response response) returns Response {
        string timestamp = time:utcToString(time:utcNow());
        log:printInfo(string `[${timestamp}] <-- ${response.statusCode}`);

        if self.logHeaders {
            log:printInfo("Response Headers: " + response.headers.toString());
        }

        if self.logBody && response.body.length() > 0 {
            string body = response.body.length() > 500
                ? response.body.substring(0, 500) + "..."
                : response.body;
            log:printInfo("Response Body: " + body);
        }

        return response;
    }

    private isolated function onError(ClientError err) returns ClientError {
        string timestamp = time:utcToString(time:utcNow());
        log:printError(string `[${timestamp}] ERROR: ${err.message()}`);
        return err;
    }
}
