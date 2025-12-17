FROM nginx:stable-alpine

COPY --chmod=644 index.html /usr/share/nginx/html/index.html

EXPOSE 80


CMD ["nginx", "-g", "daemon off;"]
