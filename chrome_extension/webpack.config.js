const path = require('path');

module.exports = {
  mode: 'production',
  entry: './firebase-bundle.js',
  output: {
    filename: 'firebase-bundle.min.js',
    path: path.resolve(__dirname, 'dist'),
    library: 'FirebaseSDK',
    libraryTarget: 'umd',
    globalObject: 'self'
  },
  module: {
    rules: [
      {
        test: /\.js$/,
        exclude: /node_modules/,
        use: {
          loader: 'babel-loader',
          options: {
            presets: ['@babel/preset-env']
          }
        }
      }
    ]
  },
  optimization: {
    minimize: true,
    usedExports: true
  },
  resolve: {
    extensions: ['.js']
  },
  devtool: false
};
