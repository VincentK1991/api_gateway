#!/usr/bin/env python3
"""
Generate a JWT token for testing the API Gateway.

Usage:
    python generate_jwt.py
    python generate_jwt.py --user-id 12345 --email user@example.com --role admin
"""

import jwt
import time
import argparse
import os

def generate_jwt_token(user_id='12345', email='user@example.com', role='admin', expires_in=3600):
    """Generate a JWT token with the given parameters."""

    # Read the secret key
    key_path = os.path.join(os.path.dirname(__file__), 'keys', 'private.key')

    if not os.path.exists(key_path):
        print(f"Error: Private key not found at {key_path}")
        print("Please run: cp keys/private.key.example keys/private.key")
        return None

    with open(key_path, 'r') as f:
        secret = f.read().strip()

    # Create payload
    payload = {
        'user_id': user_id,
        'email': email,
        'role': role,
        'iat': int(time.time()),  # Issued at
        'exp': int(time.time()) + expires_in  # Expires in specified seconds
    }

    # Generate token
    token = jwt.encode(payload, secret, algorithm='HS256')

    return token

def main():
    parser = argparse.ArgumentParser(description='Generate JWT token for API Gateway testing')
    parser.add_argument('--user-id', default='12345', help='User ID (default: 12345)')
    parser.add_argument('--email', default='user@example.com', help='User email (default: user@example.com)')
    parser.add_argument('--role', default='admin', help='User role (default: admin)')
    parser.add_argument('--expires-in', type=int, default=3600, help='Token expiration in seconds (default: 3600)')

    args = parser.parse_args()

    token = generate_jwt_token(
        user_id=args.user_id,
        email=args.email,
        role=args.role,
        expires_in=args.expires_in
    )

    if token:
        print("\n" + "="*80)
        print("JWT Token Generated Successfully!")
        print("="*80)
        print(f"\nUser ID: {args.user_id}")
        print(f"Email: {args.email}")
        print(f"Role: {args.role}")
        print(f"Expires in: {args.expires_in} seconds")
        print(f"\nToken:\n{token}")
        print("\n" + "="*80)
        print("\nTest with curl:")
        print("="*80)
        print(f'\ncurl -H "Cookie: jwt_token={token}" http://localhost/ai/')
        print("\n" + "="*80 + "\n")

if __name__ == '__main__':
    main()
