# Deliberately insecure infrastructure. Every resource trips at least one
# bulwark policy; terraform/secure is the remediated twin.

resource "aws_s3_bucket" "data" {
  bucket = "bulwark-demo-data"
}

# VIOLATION: public-read ACL exposes the bucket
resource "aws_s3_bucket_acl" "data" {
  bucket = aws_s3_bucket.data.id
  acl    = "public-read"
}

# VIOLATION: security group opens SSH to the entire internet
resource "aws_security_group" "ssh" {
  name = "bulwark-ssh"
  ingress {
    description = "ssh"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# VIOLATION: unencrypted EBS volume
resource "aws_ebs_volume" "vol" {
  availability_zone = "eu-west-1a"
  size              = 20
  encrypted         = false
}

# VIOLATION: IAM policy granting *:* on all resources
resource "aws_iam_policy" "admin" {
  name   = "bulwark-admin"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "*"
      Resource = "*"
    }]
  })
}
