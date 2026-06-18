module.exports = {
  apps: [
    {
      name: "FalStudio",
      script: "node_modules/serve/build/main.js",
      args: "-s dist -l 8081",
      interpreter: "node",
      env: {
        NODE_ENV: "production",
      }
    }
  ]
};
