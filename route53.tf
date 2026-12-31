data "aws_route53_zone" "main" {
  name = "bigbytecloud.com"
  private_zone = false
}

resource "aws_route53_record" "doom" {
  zone_id = data.aws_route53_zone.main.zone_id
  name    = "doom.bigbytecloud.com"
  type    = "CNAME"
  ttl     = 300

  records = [
    aws_lb.lb-doom.dns_name # dns name is like .id, it is telling terraform to find the dns name of
    #resource resource "aws_lb" "lb-doom".. whatever its dns name is, route53 will use it
  ]
} 