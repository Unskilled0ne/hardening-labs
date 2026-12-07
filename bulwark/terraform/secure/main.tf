# Remediated infrastructure — passes every bulwark policy.

resource "aws_s3_bucket" "data" {
  bucket = "bulwark-demo-data"
}

resource "aws_s3_bucket_acl" "data" {
  bucket = aws_s3_bucket.data.id
  acl    = "private"
}

resource "aws_security_group" "ssh" {
  name = "bulwark-ssh"
  ingress {
    description = "ssh from the bastion subnet only"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["10.0.1.0/24"]
  }
}

resource "aws_ebs_volume" "vol" {
  availability_zone = "eu-west-1a"
  size              = 20
  encrypted         = true
}

resource "aws_iam_policy" "scoped" {
  name   = "bulwark-scoped"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["s3:GetObject", "s3:PutObject"]
      Resource = "arn:aws:s3:::bulwark-demo-data/*"
    }]
  })
}
