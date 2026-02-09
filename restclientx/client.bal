// Copyright (c) 2026, Pasan Abeysekara. All rights reserved.

import ballerina/http;
import ballerina/lang.'string as strings;

// RestClient - HTTP client with Dio-like API
public class Client {
    private final http:Client httpClient;
    private final ClientOptions options;

    // Initialize a new RestClient with options
    public function init(ClientOptions options = {}) returns error? {
        self.options = options.cloneReadOnly();

        http:ClientConfiguration clientConfig = {
            timeout: <decimal>options.timeout,
            httpVersion: http:HTTP_1_1
        };

        string baseUrl = options.baseUrl != "" ? options.baseUrl : "http://localhost";
        self.httpClient = check new (baseUrl, clientConfig);
    }

    // Perform a GET request
    public function get(string path, map<string> headers = {}, map<string> queryParams = {},
            CancelToken? cancelToken = ()) returns Response|ClientError {
        RequestOptions reqOptions = {
            url: path,
            method: "GET",
            headers: headers,
            queryParams: queryParams,
            cancelToken: cancelToken
        };
        return self.request(reqOptions);
    }

    // Perform a POST request
    public function post(string path, json|string body, map<string> headers = {},
            CancelToken? cancelToken = ()) returns Response|ClientError {
        RequestOptions reqOptions = {
            url: path,
            method: "POST",
            headers: headers,
            body: body,
            cancelToken: cancelToken
        };
        return self.request(reqOptions);
    }

    // Perform a PUT request
    public function put(string path, json|string body, map<string> headers = {},
            CancelToken? cancelToken = ()) returns Response|ClientError {
        RequestOptions reqOptions = {
            url: path,
            method: "PUT",
            headers: headers,
            body: body,
            cancelToken: cancelToken
        };
        return self.request(reqOptions);
    }

    // Perform a DELETE request
    public function delete(string path, map<string> headers = {},
            CancelToken? cancelToken = ()) returns Response|ClientError {
        RequestOptions reqOptions = {
            url: path,
            method: "DELETE",
            headers: headers,
            cancelToken: cancelToken
        };
        return self.request(reqOptions);
    }

    // Generic request method with typed response
    public function request(RequestOptions options) returns Response|ClientError {
        // Check for cancellation
        if options.cancelToken is CancelToken {
            CancelToken token = <CancelToken>options.cancelToken;
            if token.isCancelled() {
                return error ClientError("Request cancelled",
                    errorType = CANCEL_ERROR);
            }
        }

        // Apply request interceptors
        RequestOptions processedOptions = options;
        foreach Interceptor interceptor in self.options.interceptors {
            if interceptor.onRequest is RequestInterceptor {
                RequestInterceptor reqInterceptor = <RequestInterceptor>interceptor.onRequest;
                RequestOptions|ClientError result = reqInterceptor(processedOptions);
                if result is ClientError {
                    return self.handleError(result);
                }
                processedOptions = result;
            }
        }

        // Build full URL with query parameters
        string fullUrl = self.buildUrl(processedOptions.url, processedOptions.queryParams);

        // Merge headers
        map<string> allHeaders = self.mergeHeaders(processedOptions.headers);

        // Execute HTTP request
        Response|ClientError response = self.executeRequest(fullUrl, processedOptions.method,
                                                            allHeaders, processedOptions.body);

        if response is ClientError {
            return self.handleError(response);
        }

        // Check for cancellation after request
        if options.cancelToken is CancelToken {
            CancelToken token = <CancelToken>options.cancelToken;
            if token.isCancelled() {
                return error ClientError("Request cancelled",
                    errorType = CANCEL_ERROR);
            }
        }

        // Apply response interceptors
        Response processedResponse = response;
        foreach Interceptor interceptor in self.options.interceptors {
            if interceptor.onResponse is ResponseInterceptor {
                ResponseInterceptor respInterceptor = <ResponseInterceptor>interceptor.onResponse;
                Response|ClientError result = respInterceptor(processedResponse);
                if result is ClientError {
                    return self.handleError(result);
                }
                processedResponse = result;
            }
        }

        return processedResponse;
    }

    // Build URL with query parameters
    private function buildUrl(string path, map<string> queryParams) returns string {
        string url = path;
        if queryParams.length() > 0 {
            string[] params = [];
            foreach [string, string] [key, value] in queryParams.entries() {
                params.push(key + "=" + value);
            }
            url = url + "?" + strings:'join("&", ...params);
        }
        return url;
    }

    // Merge default headers with request headers
    private function mergeHeaders(map<string> requestHeaders) returns map<string> {
        map<string> merged = {};
        // Copy default headers
        foreach [string, string] [key, value] in self.options.defaultHeaders.entries() {
            merged[key] = value;
        }
        // Override with request headers
        foreach [string, string] [key, value] in requestHeaders.entries() {
            merged[key] = value;
        }
        return merged;
    }

    // Execute the actual HTTP request
    private function executeRequest(string url, string method, map<string> headers,
            json|string? body) returns Response|ClientError {
        http:Response|error httpResponse;

        if method == "GET" {
            httpResponse = self.httpClient->get(url, headers);
        } else if method == "POST" {
            httpResponse = self.httpClient->post(url, body is () ? "" : body, headers);
        } else if method == "PUT" {
            httpResponse = self.httpClient->put(url, body is () ? "" : body, headers);
        } else if method == "DELETE" {
            httpResponse = self.httpClient->delete(url, headers = headers);
        } else {
            return error ClientError("Unsupported HTTP method: " + method,
                errorType = NETWORK_ERROR);
        }

        if httpResponse is error {
            return error ClientError("Network error: " + httpResponse.message(),
                errorType = NETWORK_ERROR);
        }

        // Build response
        int statusCode = httpResponse.statusCode;
        string[] headerNames = httpResponse.getHeaderNames();
        map<string[]> respHeaders = {};
        foreach string headerName in headerNames {
            string[]|http:HeaderNotFoundError headerValues = httpResponse.getHeaders(headerName);
            if headerValues is string[] {
                respHeaders[headerName] = headerValues;
            }
        }
        string|error bodyText = httpResponse.getTextPayload();

        // Handle empty body responses (e.g., 204 No Content, 205 Reset Content)
        string bodyStr = "";
        if bodyText is error {
            // For 204, 205, or empty responses, use empty string
            if statusCode == 204 || statusCode == 205 {
                bodyStr = "";
            } else {
                return error ClientError("Failed to read response body: " + bodyText.message(),
                    errorType = DECODE_ERROR, statusCode = statusCode);
            }
        } else {
            bodyStr = bodyText;
        }

        // Try to parse JSON
        json|error jsonData = ();
        if bodyStr.length() > 0 {
            jsonData = bodyStr.fromJsonString();
        }

        Response response = {
            statusCode: statusCode,
            headers: respHeaders,
            body: bodyStr,
            data: jsonData is error ? () : jsonData
        };

        // Check for non-2xx status codes
        if statusCode < 200 || statusCode >= 300 {
            return error ClientError("HTTP error: " + statusCode.toString(),
                errorType = RESPONSE_ERROR,
                statusCode = statusCode,
                responseBody = bodyStr);
        }

        return response;
    }

    // Handle errors through error interceptors
    private function handleError(ClientError err) returns ClientError {
        ClientError processedError = err;
        foreach Interceptor interceptor in self.options.interceptors {
            if interceptor.onError is ErrorInterceptor {
                ErrorInterceptor errInterceptor = <ErrorInterceptor>interceptor.onError;
                processedError = errInterceptor(processedError);
            }
        }
        return processedError;
    }

    // Parse JSON response to a record type
    public function getJson(string path, typedesc<record {}> targetType,
            map<string> headers = {}, map<string> queryParams = {})
                                    returns record {}|ClientError {
        Response|ClientError response = self.get(path, headers, queryParams);
        if response is ClientError {
            return response;
        }

        if response.data is () {
            return error ClientError("No JSON data in response",
                errorType = DECODE_ERROR,
                statusCode = response.statusCode);
        }

        json data = <json>response.data;
        record {}|error parsed = data.cloneWithType(targetType);
        if parsed is error {
            return error ClientError("Failed to parse JSON: " + parsed.message(),
                errorType = DECODE_ERROR,
                statusCode = response.statusCode,
                responseBody = response.body);
        }

        return parsed;
    }

    // Post JSON and parse response
    public function postJson(string path, json body, typedesc<record {}> targetType,
            map<string> headers = {}) returns record {}|ClientError {
        map<string> jsonHeaders = headers.clone();
        if !jsonHeaders.hasKey("Content-Type") {
            jsonHeaders["Content-Type"] = "application/json";
        }

        Response|ClientError response = self.post(path, body, jsonHeaders);
        if response is ClientError {
            return response;
        }

        if response.data is () {
            return error ClientError("No JSON data in response",
                errorType = DECODE_ERROR,
                statusCode = response.statusCode);
        }

        json data = <json>response.data;
        record {}|error parsed = data.cloneWithType(targetType);
        if parsed is error {
            return error ClientError("Failed to parse JSON: " + parsed.message(),
                errorType = DECODE_ERROR,
                statusCode = response.statusCode,
                responseBody = response.body);
        }

        return parsed;
    }
}
