# Base image: a small nginx web server
FROM nginx:alpine

# Copy our page into the folder nginx serves
COPY index.html /usr/share/nginx/html/index.html

# The app listens on port 80 inside the container
EXPOSE 80

# nginx already starts by default, written here to make it clear
CMD ["nginx", "-g", "daemon off;"]
