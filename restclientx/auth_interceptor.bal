// Copyright (c) 2026, Pasan Abeysekara. All rights reserved.

// TokenProvider function type - returns the authentication token
public type TokenProvider isolated function () returns string|error;

// AuthInterceptor adds authentication headers to requests
public isolated class AuthInterceptor {
    private final TokenProvider tokenProvider;
    private final string headerName;
    private final string scheme;

    // Initialize AuthInterceptor with a token provider
    // headerName: The header name (default: "Authorization")
    // scheme: The authentication scheme (default: "Bearer")
    public isolated function init(TokenProvider tokenProvider,
            string headerName = "Authorization",
            string scheme = "Bearer") {
        self.tokenProvider = tokenProvider;
        self.headerName = headerName;
        self.scheme = scheme;
    }

    // Get the interceptor record
    public isolated function getInterceptor() returns Interceptor {
        return {
            onRequest: function(RequestOptions options) returns RequestOptions|ClientError {
                return self.onRequest(options);
            }
        };
    }

    private isolated function onRequest(RequestOptions options) returns RequestOptions|ClientError {
        string|error token = self.tokenProvider();

        if token is error {
            return error ClientError("Failed to get authentication token: " + token.message(),
                errorType = NETWORK_ERROR);
        }

        RequestOptions modifiedOptions = options;
        map<string> newHeaders = options.headers.clone();

        // Add authentication header
        if self.scheme != "" {
            newHeaders[self.headerName] = string `${self.scheme} ${token}`;
        } else {
            newHeaders[self.headerName] = token;
        }

        return {
            url: modifiedOptions.url,
            method: modifiedOptions.method,
            headers: newHeaders,
            body: modifiedOptions.body,
            queryParams: modifiedOptions.queryParams,
            timeout: modifiedOptions.timeout,
            cancelToken: modifiedOptions.cancelToken
        };
    }
}

// Helper function to create a simple static token provider
public isolated function createStaticTokenProvider(string token) returns TokenProvider {
    return isolated function() returns string {
        return token;
    };
}

// Helper function to create a dynamic token provider
public isolated function createDynamicTokenProvider(isolated function () returns string|error provider)
    returns TokenProvider {
    return provider;
}
