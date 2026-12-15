# Deliberately vulnerable test fixture.
# The pipeline downloads log4j-core-2.14.1.jar here before building.
# scratch has no OS packages, so Trivy reports only the JAR's vulnerabilities.
FROM scratch
COPY log4j-core-2.14.1.jar /log4j-core-2.14.1.jar
