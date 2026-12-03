#!/usr/bin/env bash

readonly REPORT_DIR="test-results"
readonly GRADLE_REPORT_DIR="build/test-results/test"

is_angular_project() {
    [ -f "package.json" ] && [ -f "angular.json" ]
}

is_gradle_project() {
    [ -f "build.gradle" ] && [ -f "gradlew" ]
}

detect_project() {
    if is_angular_project && is_gradle_project; then
        echo "Error: Ambiguous project type" >&2
        return 1
    elif is_angular_project; then
        echo "angular"
    elif is_gradle_project; then
        echo "gradle"
    else
        echo "Error: Unsupported project type" >&2
        return 1
    fi
}

check_dependency() {
    local dependency="$1"

    if ! command -v "$dependency" > /dev/null 2>&1; then
        echo "Error: Missing dependency: $dependency" >&2
        return 1
    fi

    return 0
}

check_angular_dependencies() {
    check_dependency "node" || return 1
    check_dependency "npm" || return 1

    if [ ! -f "package-lock.json" ]; then
        echo "Error: package-lock.json not found" >&2
        return 1
    fi

    return 0
}

check_gradle_dependencies() {
    check_dependency "java" || return 1

    if [ ! -f "gradlew" ]; then
        echo "Error: Gradle wrapper not found" >&2
        return 1
    fi

    if [ ! -x "gradlew" ]; then
        echo "Error: Gradle wrapper is not executable" >&2
        return 1
    fi

    return 0
}

prepare_report_directory() {
    if ! rm -rf -- "$REPORT_DIR"; then
        echo "Error: Failed to remove $REPORT_DIR" >&2
        return 1
    fi

    if ! mkdir -p "$REPORT_DIR"; then
        echo "Error: Failed to create $REPORT_DIR" >&2
        return 1
    fi

    return 0
}

collect_gradle_reports() {
    local report

    for report in "$GRADLE_REPORT_DIR"/*.xml; do
        if [ -f "$report" ]; then
            if ! cp -- "$report" "$REPORT_DIR/"; then
                echo "Error: Failed to copy $report" >&2
                return 1
            fi
        fi
    done

    return 0
}

validate_reports() {
    local report

    for report in "$REPORT_DIR"/*.xml; do
        if [ -f "$report" ] && [ -s "$report" ]; then
            return 0
        fi
    done

    echo "Error: No JUnit XML reports generated" >&2
    return 1
}

run_angular_tests() {
    echo "Installing Angular dependencies..."

    if ! npm ci; then
        echo "Error: Failed to install dependencies" >&2
        return 1
    fi

    echo "Running Angular unit tests..."

    npm test
}

run_gradle_tests() {
    local test_status

    echo "Running Gradle unit tests..."

    ./gradlew clean test
    test_status=$?

    collect_gradle_reports || return 1

    return "$test_status"
}

main() {
    local project_type
    local test_status
    local report_status

    project_type=$(detect_project) || return 1

    echo "Detected project: $project_type"

    case "$project_type" in
        angular)
            check_angular_dependencies || return 1
            ;;
        gradle)
            check_gradle_dependencies || return 1
            ;;
    esac

    prepare_report_directory || return 1

    case "$project_type" in
        angular)
            run_angular_tests
            test_status=$?
            ;;
        gradle)
            run_gradle_tests
            test_status=$?
            ;;
    esac

    validate_reports
    report_status=$?

    if [ "$test_status" -ne 0 ]; then
        echo "Error: Test execution failed" >&2
        return "$test_status"
    fi

    if [ "$report_status" -ne 0 ]; then
        return 1
    fi

    echo "All tests passed successfully"
    echo "JUnit reports available in $REPORT_DIR/"

    return 0
}

main "$@"
