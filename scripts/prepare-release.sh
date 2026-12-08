#!/usr/bin/env bash

set -euo pipefail

update_angular_version() {
    local version="$1"

    echo "Updating Angular version to $version"

    npm version "$version" \
        --no-git-tag-version \
        --allow-same-version \
        --ignore-scripts
}

update_java_version() {
    local version="$1"
    local version_count
    local grep_status=0

    version_count=$(grep -c "^version = " build.gradle) || grep_status=$?

    if [[ "$grep_status" -gt 1 ]]; then
        echo "Error: Unable to read build.gradle" >&2
        return 1
    fi

    if [[ "$version_count" -ne 1 ]]; then
        echo "Error: Expected exactly one version declaration in build.gradle" >&2
        return 1
    fi

    echo "Updating Java version to $version"

    sed -i.bak "s/^version = .*/version = '$version'/" build.gradle
    rm build.gradle.bak
}

is_angular_project() {
    [[ -f "angular.json" && -f "package.json" ]]
}

is_java_project() {
    [[ -f "build.gradle" && -f "gradlew" ]]
}

update_project_version() {
    local version="$1"

    if is_angular_project && is_java_project; then
        echo "Error: Ambiguous project type" >&2
        return 1
    elif is_angular_project; then
        update_angular_version "$version"
    elif is_java_project; then
        update_java_version "$version"
    else
        echo "Error: Unsupported project type" >&2
        return 1
    fi
}

publish_docker_image() {
    local version="$1"
    local image_name

    image_name=$(printf '%s' "$IMAGE_NAME" | tr '[:upper:]' '[:lower:]')

    echo "Publishing Docker image: $REGISTRY/$image_name:$version"

    docker buildx build \
        --platform linux/amd64 \
        --tag "$REGISTRY/$image_name:$version" \
        --push .
}

main() {
    local version="${1:-}"

    if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        echo "Error: Invalid release version" >&2
        return 1
    fi

    if [[ -z "${REGISTRY:-}" || -z "${IMAGE_NAME:-}" ]]; then
        echo "Error: Missing Docker registry configuration" >&2
        return 1
    fi

    update_project_version "$version"
    publish_docker_image "$version"

    echo "Release $version prepared successfully"
}

main "$@"
