FROM gcr.io/distroless/base-nossl-debian13:nonroot

ARG DB_URL=jdbc:postgresql://localhost:5432/gcdb
ARG DB_USER=gcdbUser

ENV DB_URL=$DB_URL
ENV DB_USER=$DB_USER

WORKDIR /app
COPY --chmod=755 target/grade-compass app

EXPOSE 8080
ENTRYPOINT ["/app/app"]