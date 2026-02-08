import type { NextConfig } from 'next';

const nextConfig: NextConfig = {
  async rewrites() {
    const apiBase =
      process.env['services__project-template-api__http__0'] ||
      process.env['services__project-template-api__https__0'];

    // Only add rewrites if the API base URL is configured
    if (!apiBase) {
      return [];
    }

    return [
      {
        source: '/api/:path*',
        destination: `${apiBase}/:path*`,
      },
    ];
  },
};

export default nextConfig;
