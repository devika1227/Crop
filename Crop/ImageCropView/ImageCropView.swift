//
//  ImageCropView.swift
//  Crop
//
//  Created by Devika on 28/11/2026.
//

import UIKit

class ImageCropView: UIView {
   
    enum RatioType: Int, CaseIterable {
        case max, square, rect3x4,  rect4x3
 
        var ratio: CGFloat {
            switch self {
            case .square, .max:
                return 1
            case .rect4x3:
                return 4/3
            case .rect3x4:
                return 3/4
            }
        }
    }

    private var buttonSize = CGSize(width: 48.0, height: 48.0)
    private var middleButtonSize = CGSize(width: 10.0, height: 10.0)
    private var lineButtonTouchPoint: CGPoint?
    
    private var cropLeadingConstraint: NSLayoutConstraint?
    private var cropTrailingConstraint: NSLayoutConstraint?
    private var cropTopConstraint: NSLayoutConstraint?
    private var cropBottomConstraint: NSLayoutConstraint?
    
    private var cropLeadingInitialConstraint: NSLayoutConstraint?
    private var cropTrailingInitialConstraint: NSLayoutConstraint?
    private var cropTopInitialConstraint: NSLayoutConstraint?
    private var cropBottomInitialConstraint: NSLayoutConstraint?
    
    var ratioType: RatioType = .max {
        didSet {
            self.updateCropLineBasedOnRatioTypeIfNeeded(animated: true)
        }
    }

    // Set Image
    @IBInspectable
    public var image: UIImage? {
        get {
            return self.imageView.image
        }
        set {
            self.imageView.image = newValue
            self.scrollView.setZoomScale(1, animated: false)
            self.initVariables()
            self.cropLineHidden(newValue)
            self.scrollView.layoutIfNeeded()
            self.dimLayerMask(animated: false)
            DispatchQueue.main.async { [weak self] in
                self?.imageAdjustment(animated: false)
                self?.dimLayerMask(animated: false)
            }
        }
    }
    
    // Color of dim view not in the crop area
    @IBInspectable
    public var dimBackgroundColor: UIColor? {
        get {
            return self.dimView.backgroundColor
        } set {
            self.dimView.backgroundColor = newValue
        }
    }
    
    // Minimum zoom for scrolling
    @IBInspectable
    public var scrollViewMinimumZoomScale: CGFloat {
        get {
            return self.scrollView.minimumZoomScale
        } set {
            self.scrollView.minimumZoomScale = newValue
        }
    }
    
    // Maximum zoom for scrolling
    @IBInspectable
    public var scrollViewMaximumZoomScale: CGFloat {
        get {
            return self.scrollView.maximumZoomScale
        } set {
            self.scrollView.maximumZoomScale = newValue
        }
    }
        
    lazy private var scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        self.addSubview(scrollView)
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        self.edgesConstraint(subView: scrollView, constant: padding)
        return scrollView
    }()
    
    lazy var imageView: UIImageView = {
        let imageView = UIImageView()
        self.scrollView.addSubview(imageView)
        imageView.center = self.scrollView.center
        imageView.translatesAutoresizingMaskIntoConstraints = false
        self.scrollView.edgesConstraint(subView: imageView, constant: 0)
        self.scrollView.sizeConstraint(subView: imageView, constant: 0)
        return imageView
    }()
    
    lazy private var dimView: CropDimView = {
        self.scrollView.alpha = 1
        let view = CropDimView()
        self.addSubview(view)
        view.translatesAutoresizingMaskIntoConstraints = false
        self.edgesConstraint(subView: view, constant: padding)
        return view
    }()
    
    lazy var cropView: CropView = {
        self.dimView.alpha = 1
        let cropView = CropView()
        cropView.delegate = self
        self.addSubview(cropView)
        cropView.translatesAutoresizingMaskIntoConstraints = false
        
        self.cropLeadingConstraint = self.leadingConstraint(subView: cropView, constant: -padding).priority(945)
        self.cropTrailingConstraint = self.trailingConstraint(subView: cropView, constant: padding).priority(945)
        self.cropTopConstraint = self.topConstraint(subView: cropView, constant: -padding).priority(945)
        self.cropBottomConstraint = self.bottomConstraint(subView: cropView, constant: padding).priority(945)
        
        self.cropLeadingInitialConstraint = self.leadingConstraint(subView: cropView, constant: -padding).priority(945)
        self.cropTrailingInitialConstraint = self.trailingConstraint(subView: cropView, constant: padding).priority(945)
        self.cropTopInitialConstraint = self.topConstraint(subView: cropView, constant: -padding).priority(945)
        self.cropBottomInitialConstraint = self.bottomConstraint(subView: cropView, constant: padding).priority(945)
        return cropView
    }()
    
    public var cropAlpha: CGFloat = 0 {
        willSet {
            self.dimView.alpha = newValue
            self.cropView.alpha = newValue
            self.topCenterButton.alpha = newValue
            self.leftCenterButton.alpha = newValue
            self.rightCenterButton.alpha = newValue
            self.bottomCenterButton.alpha = newValue
            self.topButton.alpha = newValue
            self.bottomButton.alpha = newValue
            self.leftButton.alpha = newValue
            self.rightButton.alpha = newValue
            self.leftTopCornerButton.alpha = newValue
            self.rightTopCornerButton.alpha = newValue
            self.leftBottomCornerButton.alpha = newValue
            self.rightBottomCornerButton.alpha = newValue
        }
    }
    
    // Line color of crop view
    public var cropLineColor: UIColor? {
        get {
            return self.cropView.lineColor
        } set {
            self.cropView.lineColor = newValue
            self.cropInnerLineColor = UIColor.black.withAlphaComponent(0.3)
            self.topCenterButton.edgeLine(newValue)
            self.leftCenterButton.edgeLine(newValue)
            self.rightCenterButton.edgeLine(newValue)
            self.bottomCenterButton.edgeLine(newValue)
            self.leftButton.edgeLine(newValue)
            self.topButton.edgeLine(newValue)
            self.rightButton.edgeLine(newValue)
            self.bottomButton.edgeLine(newValue)
            self.leftTopCornerButton.edgeLine(newValue)
            self.rightTopCornerButton.edgeLine(newValue)
            self.leftBottomCornerButton.edgeLine(newValue)
            self.rightBottomCornerButton.edgeLine(newValue)
        }
    }
    
    // Inner line color of crop view
    public var cropInnerLineColor: UIColor? {
        get {
            return self.cropView.innerLineColor
        } set {
            self.cropView.innerLineColor = newValue
        }
    }
    
    var padding: CGFloat {
        return 15.0
    }
    
    private var initialEdgeInset: UIEdgeInsets {
        guard
            let cropLeadingInitialConstraint = self.cropLeadingInitialConstraint,
            let cropTrailingInitialConstraint = self.cropTrailingInitialConstraint,
            let cropTopInitialConstraint = self.cropTopInitialConstraint,
            let cropBottomInitialConstraint = self.cropBottomInitialConstraint
                else { return .zero }
        return .init(top: abs(cropTopInitialConstraint.constant),
                     left: abs(cropLeadingInitialConstraint.constant),
                     bottom: abs(cropBottomInitialConstraint.constant),
                     right: abs(cropTrailingInitialConstraint.constant))
    }
    
    public override func awakeFromNib() {
        super.awakeFromNib()
        self.initVariables()
    }
    
    public override init(frame: CGRect) {
        super.init(frame: frame)
        self.initVariables()
    }
    
    public required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
    }
    
    public override func layoutSubviews() {
        super.layoutSubviews()
        self.updateConstraintsIfNeeded()
    }
    
    // Crop view center button
    lazy var topCenterButton: LineButton = {
        let button = LineButton(.topCenter, buttonSize: buttonSize)
        //button.backgroundColor = .red.withAlphaComponent(0.5)
        button.addTarget(self, action: #selector(self.cropButtonTopDrag(_:forEvent:)), for: .touchDragInside)
        self.addSubview(button)
        self.topConstraint(item: cropView, subView: button, constant: buttonSize.height)
        self.centerXConstraint(item: self.cropView, subView: button)
        return button
    }()
    
    lazy var leftCenterButton: LineButton = {
        let button = LineButton(.leftCenter, buttonSize: buttonSize)
        //button.backgroundColor = .red.withAlphaComponent(0.5)
        button.addTarget(self, action: #selector(self.cropButtonLeftDrag(_:forEvent:)), for: .touchDragInside)
        self.addSubview(button)
        self.leadingConstraint(item: cropView, subView: button, constant: buttonSize.height)
        self.centerYConstraint(item: self.cropView, subView: button)
        return button
    }()
    lazy var rightCenterButton: LineButton = {
        let button = LineButton(.rightCenter, buttonSize: buttonSize)
        //button.backgroundColor = .red.withAlphaComponent(0.5)
        button.addTarget(self, action: #selector(self.cropButtonRightDrag(_:forEvent:)), for: .touchDragInside)
        self.addSubview(button)
        self.trailingConstraint(item: cropView, subView: button, constant: -buttonSize.height)
        self.centerYConstraint(item: self.cropView, subView: button)
        return button
    }()
    
    lazy var bottomCenterButton: LineButton = {
        let button = LineButton(.bottomCenter, buttonSize: buttonSize)
        //button.backgroundColor = .red.withAlphaComponent(0.5)
        button.addTarget(self, action: #selector(self.cropButtonBottomDrag(_:forEvent:)), for: .touchDragInside)
        self.addSubview(button)
        self.bottomConstraint(item: cropView, subView: button, constant: -buttonSize.height)
        self.centerXConstraint(item: self.cropView, subView: button)
        return button
    }()
    
    // Crop view side edge button
    lazy var topButton: LineButton = {
        let button = LineButton(.top, buttonSize: middleButtonSize)
        //button.backgroundColor = .green.withAlphaComponent(0.5)
        button.addTarget(self, action: #selector(self.cropButtonTopDrag(_:forEvent:)), for: .touchDragInside)
        self.addSubview(button)
        self.topConstraint(item: self.cropView, subView: button, constant: 0)
        self.centerXConstraint(item: self.cropView, subView: button)
        self.widthConstraint(item: self.cropView, subView: button, constant: 0, multiplier: 1.0, relatedBy: .equal)
        return button
    }()
    
    lazy var leftButton: LineButton = {
        let button = LineButton(.left, buttonSize: middleButtonSize)
        //button.backgroundColor = .green.withAlphaComponent(0.5)
        button.addTarget(self, action: #selector(self.cropButtonLeftDrag(_:forEvent:)), for: .touchDragInside)
        self.addSubview(button)
        self.leadingConstraint(item: self.cropView, subView: button, constant: 0)
        self.centerYConstraint(item: self.cropView, subView: button)
        self.heightConstraint(item: self.cropView, subView: button, constant: 0, multiplier: 1.0, relatedBy: .equal)
        return button
    }()
    
    lazy var rightButton: LineButton = {
        let button = LineButton(.right, buttonSize: middleButtonSize)
        //button.backgroundColor = .green.withAlphaComponent(0.5)
        button.addTarget(self, action: #selector(self.cropButtonRightDrag(_:forEvent:)), for: .touchDragInside)
        self.addSubview(button)
        self.centerYConstraint(item: self.cropView, subView: button)
        self.trailingConstraint(item: self.cropView, subView: button, constant: 0)
        self.heightConstraint(item: self.cropView, subView: button, constant: 0, multiplier: 1.0, relatedBy: .equal)
        return button
    }()
    
    lazy var bottomButton: LineButton = {
        let button = LineButton(.bottom, buttonSize: middleButtonSize)
        //button.backgroundColor = .green.withAlphaComponent(0.5)
        button.addTarget(self, action: #selector(self.cropButtonBottomDrag(_:forEvent:)), for: .touchDragInside)
        self.addSubview(button)
        self.bottomConstraint(item: self.cropView, subView: button, constant: 0)
        self.centerXConstraint(item: self.cropView, subView: button)
        self.widthConstraint(item: self.cropView, subView: button, constant: 0, multiplier: 1.0, relatedBy: .equal)
        return button
    }()
    
    // Crop view corner button
    lazy var leftTopCornerButton: LineButton = {
        let button = LineButton(.leftTopCorner, buttonSize: buttonSize)
        //button.backgroundColor = .yellow.withAlphaComponent(0.5)
        let cropView = self.cropView
        self.addSubview(button)
        self.topConstraint(item: self.cropView, subView: button, constant: CropView.lineWidth*1.5)
        self.leadingConstraint(item: self.cropView, subView: button, constant: CropView.lineWidth*1.5)
        button.addTarget(self, action: #selector(self.cropButtonLeftTopDrag(_:forEvent:)), for: .touchDragInside)
        return button
    }()
    
    lazy var leftBottomCornerButton: LineButton = {
        let button = LineButton(.leftBottomCorner, buttonSize: buttonSize)
        //button.backgroundColor = .yellow.withAlphaComponent(0.5)
        self.addSubview(button)
        self.bottomConstraint(item: self.cropView, subView: button, constant: -CropView.lineWidth*1.5)
        self.leadingConstraint(item: self.cropView, subView: button, constant: CropView.lineWidth*1.5)
        button.addTarget(self, action: #selector(self.cropButtonLeftBottomDrag(_:forEvent:)), for: .touchDragInside)
        return button
    }()
    
    lazy var rightTopCornerButton: LineButton = {
        let button = LineButton(.rightTopCorner, buttonSize: buttonSize)
        //button.backgroundColor = .yellow.withAlphaComponent(0.5)
        self.addSubview(button)
        self.topConstraint(item: self.cropView, subView: button, constant: CropView.lineWidth*1.5)
        self.trailingConstraint(item: self.cropView, subView: button, constant: -CropView.lineWidth*1.5)
        button.addTarget(self, action: #selector(self.cropButtonRightTopDrag(_:forEvent:)), for: .touchDragInside)
        return button
    }()
    
    lazy var rightBottomCornerButton: LineButton = {
        let button = LineButton(.rightBottomCorner, buttonSize: buttonSize)
        //button.backgroundColor = .yellow.withAlphaComponent(0.5)
        self.addSubview(button)
        self.bottomConstraint(item: self.cropView, subView: button, constant: -CropView.lineWidth*1.5)
        self.trailingConstraint(item: self.cropView, subView: button, constant: -CropView.lineWidth*1.5)
        button.addTarget(self, action: #selector(self.cropButtonRightBottomDrag(_:forEvent:)), for: .touchDragInside)
        return button
    }()
    
    public func crop(_ handler: ((Error?, UIImage?) -> Void)? = nil) {
        guard let image = self.imageView.image,
              let cgImage = image.cgImage else {
            let error = NSError(domain: "Image is empty.", code: 404, userInfo: nil)
            handler?(error, nil)
            return
        }

        DispatchQueue.main.async {
            // Inner crop rect (excluding border lineWidth), converted into imageView's coordinate space
            let inset = CropView.lineWidth
            let innerCropRectInSelf = self.cropView.frame.insetBy(dx: inset, dy: inset)
            let cropRectInImageView = self.convert(innerCropRectInSelf, to: self.imageView)

            // If imageView.bounds == image.size (standard scrollView zoom setup),
            //    map directly from imageView points -> image points -> pixel coordinates.
            let imagePointSize = image.size
            let viewPointSize = self.imageView.bounds.size

            guard viewPointSize.width > 0, viewPointSize.height > 0 else {
                let error = NSError(domain: "Invalid imageView bounds.", code: 503, userInfo: nil)
                handler?(error, nil)
                return
            }

            let scaleX = imagePointSize.width / viewPointSize.width
            let scaleY = imagePointSize.height / viewPointSize.height

            // Convert to image point space, then to pixel space (cgImage)
            let pixelScale = image.scale
            var cropRectInPixels = CGRect(
                x: cropRectInImageView.origin.x * scaleX * pixelScale,
                y: cropRectInImageView.origin.y * scaleY * pixelScale,
                width: cropRectInImageView.width * scaleX * pixelScale,
                height: cropRectInImageView.height * scaleY * pixelScale
            )

            // Clamp to valid cgImage pixel bounds
            let imagePixelBounds = CGRect(x: 0, y: 0, width: cgImage.width, height: cgImage.height)
            cropRectInPixels = cropRectInPixels.intersection(imagePixelBounds).integral

            guard !cropRectInPixels.isNull,
                  cropRectInPixels.width > 0,
                  cropRectInPixels.height > 0,
                  let croppedCGImage = cgImage.cropping(to: cropRectInPixels) else {
                let error = NSError(domain: "There is no image in the Crop area.", code: 503, userInfo: nil)
                handler?(error, nil)
                return
            }

            let croppedImage = UIImage(
                cgImage: croppedCGImage,
                scale: image.scale,
                orientation: image.imageOrientation
            )
            handler?(nil, croppedImage)
        }
    }
    
    public func updateImage(image: UIImage?) {
        self.imageView.image = image
    }
}

extension ImageCropView {
    // Side, edge  and corner buttons group
    var lineButtonGroup: [LineButton] {
        return [self.topCenterButton, self.leftCenterButton, self.rightCenterButton, self.bottomCenterButton, self.topButton, self.leftButton, self.bottomButton, self.rightButton, self.leftTopCornerButton, self.rightTopCornerButton, self.leftBottomCornerButton, self.rightBottomCornerButton]
    }
    
    func initVariables() {
        self.scrollView.clipsToBounds = true
        self.scrollView.isUserInteractionEnabled = false
        self.scrollView.showsVerticalScrollIndicator = false
        self.scrollView.showsHorizontalScrollIndicator = false
        self.imageView.clipsToBounds = true
        self.imageView.contentMode = .scaleToFill
        self.cropLineHidden(self.image)
        self.cropLineColor = .clear
        self.dimBackgroundColor = self.dimBackgroundColor ?? UIColor(white: 0, alpha: 0.6)
        self.lineButtonGroup.forEach {
            $0.delegate = self
            $0.addTarget(self, action: #selector(self.cropButtonTouchDown(_:forEvent:)), for: .touchDown)
            $0.addTarget(self, action: #selector(self.cropButtonTouchUpInside(_:forEvent:)), for: .touchUpInside)
            $0.addTarget(self, action: #selector(self.cropButtonTouchDown(_:forEvent:)), for: .touchDragOutside)
        }
    }
    
    // Does not display crop lines when the image is nil.
    func cropLineHidden(_ image: UIImage?) {
        self.cropView.alpha = image == nil ? 0 : 1
        self.topCenterButton.alpha = image == nil ? 0 : 1
        self.leftCenterButton.alpha = image == nil ? 0 : 1
        self.bottomCenterButton.alpha = image == nil ? 0 : 1
        self.rightCenterButton.alpha = image == nil ? 0 : 1
        self.topButton.alpha = image == nil ? 0 : 1
        self.rightButton.alpha = image == nil ? 0 : 1
        self.bottomButton.alpha = image == nil ? 0 : 1
        self.leftButton.alpha = image == nil ? 0 : 1
        self.leftTopCornerButton.alpha = image == nil ? 0 : 1
        self.rightTopCornerButton.alpha = image == nil ? 0 : 1
        self.leftBottomCornerButton.alpha = image == nil ? 0 : 1
        self.rightBottomCornerButton.alpha = image == nil ? 0 : 1
    }
}

extension ImageCropView {
    
    func imageAdjustment(duration: TimeInterval = 0.4, animated: Bool) {
        let point = CGPoint.init(x: (self.bounds.minX + padding) - CropView.lineWidth, y: (self.bounds.minY + padding) - CropView.lineWidth)
        self.cropLeadingConstraint?.constant = -point.x
        self.cropTrailingConstraint?.constant = point.x
        self.cropTopConstraint?.constant = -point.y
        self.cropBottomConstraint?.constant = point.y
        //Update Initial Constraints
        self.cropLeadingInitialConstraint?.constant = -point.x
        self.cropTrailingInitialConstraint?.constant = point.x
        self.cropTopInitialConstraint?.constant = -point.y
        self.cropBottomInitialConstraint?.constant = point.y
        if animated {
            UIView.animate(withDuration: duration, delay: 0, options: UIView.AnimationOptions.curveEaseInOut, animations: {
                self.layoutIfNeeded()
                self.scrollView.layoutIfNeeded()
                self.scrollView.updateConstraintsIfNeeded()
                self.updateConstraintsIfNeeded()
            }, completion: nil)
        }
    }
    
    func updateCropLineBasedOnRatioTypeIfNeeded(duration: TimeInterval = 0.4, animated: Bool) {
        let imageFrame = self.imageFrame()
        let parentVertical = imageFrame.size.width < imageFrame.size.height

        ///Set the initial constaint as a current constraint
        if parentVertical {
           switch self.ratioType {
            case .max:
               self.cropLeadingConstraint?.constant = self.cropLeadingInitialConstraint?.constant ?? 0
               self.cropTrailingConstraint?.constant = self.cropTrailingInitialConstraint?.constant ?? 0
               self.cropTopConstraint?.constant = self.cropTopInitialConstraint?.constant ?? 0
               self.cropBottomConstraint?.constant = self.cropBottomInitialConstraint?.constant ?? 0
            default:
               
               if let newMaskRect = calculateCropRect(frameRatio: Float(self.ratioType.ratio), inputRect: cropView.frame) {
                   var top =  -(newMaskRect.minY)
                   var bottom = (self.bounds.height - newMaskRect.maxY)
                   var leading = -(newMaskRect.minX)
                   var trailing = (self.bounds.width - newMaskRect.maxX)
                                      
                   let cropLimit = self.buttonSize.height * 2.5
                   if newMaskRect.width < cropLimit {
                       let extraWidth = (cropLimit - newMaskRect.width) / 2
                       top += extraWidth
                       bottom -= extraWidth
                       leading += extraWidth
                       trailing -= extraWidth
                   }
                   if newMaskRect.height < cropLimit {
                       let extraHeight = (cropLimit - newMaskRect.height) / 2
                       top += extraHeight
                       bottom -= extraHeight
                       leading += extraHeight
                       trailing -= extraHeight
                   }
                   
                   self.cropTopConstraint?.constant = top
                   self.cropBottomConstraint?.constant = bottom
                   self.cropLeadingConstraint?.constant = leading
                   self.cropTrailingConstraint?.constant = trailing
               }
            }
        } else {
            self.cropTopConstraint?.constant = self.cropTopInitialConstraint?.constant ?? 0
            self.cropBottomConstraint?.constant = self.cropBottomInitialConstraint?.constant ?? 0
        }
        self.dimLayerMask(animated: animated)
        if animated {
            UIView.animate(withDuration: duration, delay: 0, options: UIView.AnimationOptions.curveEaseInOut, animations: {
                self.layoutIfNeeded()
                self.scrollView.layoutIfNeeded()
                self.scrollView.updateConstraintsIfNeeded()
                self.updateConstraintsIfNeeded()
            }, completion: nil )
        }
    }

    private func calculateCropRect(frameRatio: Float, inputRect: CGRect) -> CGRect? {
        let imgRatio = Float(inputRect.width / inputRect.height)
        var left = inputRect.origin.x
        var top = inputRect.origin.y
        var right = inputRect.origin.x + inputRect.size.width
        var bottom = inputRect.origin.y + inputRect.size.height

        if frameRatio >= imgRatio {
            let hy = (top + bottom) * 0.5
            let hh = inputRect.size.width / CGFloat(frameRatio) * 0.5
            top = hy - hh
            bottom = hy + hh
        } else if frameRatio < imgRatio {
            let hx = (left + right) * 0.5
            let hw = inputRect.size.height * CGFloat(frameRatio) * 0.5
            left = hx - hw
            right = hx + hw
        }

        let w = right - left
        let h = bottom - top
        let cx = left + w / 2
        let cy = top + h / 2

        return CGRect(x: cx - w / 2, y: cy - h / 2, width: w, height: h)
    }
}

extension ImageCropView {
    // Modify the dim screen mask.
    func dimLayerMask(_ duration: TimeInterval = 0.4, animated: Bool) {
        guard let cropLeadingConstraint = self.cropLeadingConstraint,
              let cropTrailingConstraint = self.cropTrailingConstraint,
              let cropTopConstraint = self.cropTopConstraint,
              let cropBottomConstraint = self.cropBottomConstraint
        else { return }
        let width = self.scrollView.bounds.width - (-cropLeadingConstraint.constant + cropTrailingConstraint.constant)
        let height = self.scrollView.bounds.height - (-cropTopConstraint.constant + cropBottomConstraint.constant)
        
        for constraint in self.leftButton.constraints where constraint.firstAttribute == .height {
            constraint.constant = height - 100.0
        }
        for constraint in self.rightButton.constraints where constraint.firstAttribute == .height {
            constraint.constant = height - 100.0
        }
        for constraint in self.topButton.constraints where constraint.firstAttribute == .width {
            constraint.constant = width - 100.0
        }
        for constraint in self.bottomButton.constraints where constraint.firstAttribute == .width {
            constraint.constant = width - 100.0
        }
        self.dimView.layoutIfNeeded()
        
        let path = UIBezierPath(rect: CGRect(
            x: -cropLeadingConstraint.constant - (padding - CropView.lineWidth),
            y: -cropTopConstraint.constant - (padding - CropView.lineWidth),
            width: width + ((padding - CropView.lineWidth) * 2),
            height: height + ((padding - CropView.lineWidth) * 2)
        ))
        path.append(UIBezierPath(rect: self.dimView.bounds))
        
        self.dimView.mask(path.cgPath, duration: duration, animated: animated)
    }
}

extension ImageCropView {
    // Touch Down Button
    @objc func cropButtonTouchDown(_ sender: LineButton, forEvent event: UIEvent) {
        guard let touch = event.touches(for: sender)?.first else { return }
        self.lineButtonTouchPoint = touch.location(in: self.cropView)
        self.dimLayerMask(animated: false)
        self.lineButtonGroup
            .filter { sender != $0 }
            .forEach { $0.isUserInteractionEnabled = false }
    }
    
    // Touch Up Inside Button
    @objc func cropButtonTouchUpInside(_ sender: LineButton, forEvent event: UIEvent) {
        guard self.ratioType == .max else {
            return
        }
        self.lineButtonTouchPoint = nil
        self.dimLayerMask(animated: false)
        self.lineButtonGroup
            .forEach { $0.isUserInteractionEnabled = true }
    }
    
    func cropButtonDrag(_ sender: LineButton, forEvent event: UIEvent) -> CGPoint? {
        guard let touch = event.touches(for: sender)?.first else { return nil }
        return touch.location(in: self.cropView)
    }
    
    //Top Drag
    @objc func cropButtonTopDrag(_ sender: LineButton, forEvent event: UIEvent) {
        guard let cropTopConstraint =  self.cropTopConstraint,
              let cropBottomConstraint =  self.cropBottomConstraint else { return }
        guard let touchPoint = self.lineButtonTouchPoint,
              let currentPoint = self.cropButtonDrag(sender, forEvent: event) else { return }
        self.dragTopButton(currentPoint: currentPoint,
                           touchPoint: touchPoint,
                           constraintY: (top: cropTopConstraint, bottom: cropBottomConstraint))
    }
    func dragTopButton(currentPoint: CGPoint, touchPoint: CGPoint, constraintY: (top: NSLayoutConstraint, bottom: NSLayoutConstraint)){
        let vConstant = constraintY.top.constant - (currentPoint.y - touchPoint.y)
        if vConstant < (cropTopInitialConstraint?.constant ?? 0) {
            switch self.ratioType {
            case .max:
                let distance = self.bounds.height - (constraintY.bottom.constant - vConstant)
                guard !self.minimumCropSizeReached(lineType: .top, distance: distance) else {
                    return
                }
                self.cropTopConstraint?.constant = vConstant
                self.dimLayerMask(animated: false)
            default:
                let distance = (currentPoint.y - touchPoint.y)
                guard !self.minimumCropSizeReached(lineType: .top, distance: distance) else {
                    return
                }
                let leadConstraint = (self.cropLeadingConstraint?.constant ?? 0) - distance / 2
                let trailConstraint = (self.cropTrailingConstraint?.constant ?? 0) + distance / 2
                if leadConstraint > (self.cropLeadingInitialConstraint?.constant ?? 0) || trailConstraint < (self.cropTrailingInitialConstraint?.constant ?? 0) {
                    return
                }
                self.startAdjustmentBasedOnRatio(lineType: .top,
                                                 constant: vConstant,
                                                 currentPoint: currentPoint,
                                                 constraint1: leadConstraint,
                                                 constraint2: trailConstraint)
            }
        }
    }
    
    //Left Drag
    @objc func cropButtonLeftDrag(_ sender: LineButton, forEvent event: UIEvent) {
        guard let cropLeadingConstraint = self.cropLeadingConstraint,
              let cropTrailingConstraint = self.cropTrailingConstraint else { return }
        guard let touchPoint = self.lineButtonTouchPoint,
              let currentPoint = self.cropButtonDrag(sender, forEvent: event) else { return }
        self.dragLeftButton(currentPoint: currentPoint,
                            touchPoint: touchPoint,
                            constraintX: (lead: cropLeadingConstraint, trail: cropTrailingConstraint))
    }
    func dragLeftButton(currentPoint: CGPoint, touchPoint: CGPoint, constraintX: (lead: NSLayoutConstraint, trail: NSLayoutConstraint)){
        let hConstant = constraintX.lead.constant - (currentPoint.x - touchPoint.x)
        if hConstant < (self.cropLeadingInitialConstraint?.constant ?? 0) {
            switch self.ratioType {
            case .max:
                let distance = self.bounds.width - (constraintX.trail.constant - hConstant)
                guard !self.minimumCropSizeReached(lineType: .left, distance: distance) else {
                    return
                }
                self.cropLeadingConstraint?.constant = hConstant
                self.dimLayerMask(animated: false)
            default:
                let distance = (currentPoint.x - touchPoint.x)
                guard !self.minimumCropSizeReached(lineType: .left, distance: distance) else {
                    return
                }
                let topConstraint = (self.cropTopConstraint?.constant ?? 0) - distance / 2
                let bottomConstraint = (self.cropBottomConstraint?.constant ?? 0) + distance / 2
                if topConstraint > (self.cropTopInitialConstraint?.constant ?? 0) || bottomConstraint < (self.cropBottomInitialConstraint?.constant ?? 0) {
                    return
                }
                self.startAdjustmentBasedOnRatio(lineType: .left,
                                                 constant: hConstant,
                                                 currentPoint: currentPoint,
                                                 constraint1: topConstraint,
                                                 constraint2: bottomConstraint)
            }
        }
    }
    
    //Right Drag
    @objc func cropButtonRightDrag(_ sender: LineButton, forEvent event: UIEvent) {
        guard let cropLeadingConstraint = self.cropLeadingConstraint,
              let cropTrailingConstraint = self.cropTrailingConstraint else { return }
        guard let touchPoint = self.lineButtonTouchPoint,
              let currentPoint = self.cropButtonDrag(sender, forEvent: event) else { return }
        self.dragRightButton(currentPoint: currentPoint,
                             touchPoint: touchPoint,
                             constraintX: (lead: cropLeadingConstraint, trail: cropTrailingConstraint))
    }
    func dragRightButton(currentPoint: CGPoint, touchPoint: CGPoint, constraintX: (lead: NSLayoutConstraint, trail: NSLayoutConstraint)){
        let hConstant = constraintX.trail.constant - (currentPoint.x - touchPoint.x)
        if hConstant > (self.cropTrailingInitialConstraint?.constant ?? 0) {
            switch self.ratioType {
            case .max:
                let distance = self.bounds.width - abs(constraintX.lead.constant - hConstant)
                guard !self.minimumCropSizeReached(lineType: .right, distance: distance) else {
                    return
                }
                self.lineButtonTouchPoint?.x = currentPoint.x
                self.cropTrailingConstraint?.constant = hConstant
                self.dimLayerMask(animated: false)
            default:
                let distance = (currentPoint.x - touchPoint.x)
                guard !self.minimumCropSizeReached(lineType: .right, distance: distance) else {
                    return
                }
                let topConstraint = (self.cropTopConstraint?.constant ?? 0) + distance / 2
                let bottomConstraint = (self.cropBottomConstraint?.constant ?? 0) - distance / 2
                if topConstraint > (self.cropTopInitialConstraint?.constant ?? 0) || bottomConstraint < (self.cropBottomInitialConstraint?.constant ?? 0) {
                    return
                }
                self.startAdjustmentBasedOnRatio(lineType: .right,
                                                 constant: hConstant,
                                                 currentPoint: currentPoint,
                                                 constraint1: topConstraint,
                                                 constraint2: bottomConstraint)
            }
        }
    }
    
    //Bottom Drag
    @objc func cropButtonBottomDrag(_ sender: LineButton, forEvent event: UIEvent) {
        guard let cropTopConstraint =  self.cropTopConstraint,
              let cropBottomConstraint =  self.cropBottomConstraint else { return }
        guard let touchPoint = self.lineButtonTouchPoint,
              let currentPoint = self.cropButtonDrag(sender, forEvent: event) else { return }
        self.dragBottomButton(currentPoint: currentPoint,
                              touchPoint: touchPoint,
                              constraintY: (top: cropTopConstraint, bottom: cropBottomConstraint))
    }
    func dragBottomButton(currentPoint: CGPoint, touchPoint: CGPoint, constraintY: (top: NSLayoutConstraint, bottom: NSLayoutConstraint)) {
        let vConstant = constraintY.bottom.constant - (currentPoint.y - touchPoint.y)
        if vConstant > (self.cropBottomInitialConstraint?.constant ?? 0) {
            switch self.ratioType {
            case .max:
                let distance = self.bounds.height - (abs(constraintY.top.constant) + vConstant)
                guard !self.minimumCropSizeReached(lineType: .bottom, distance: distance) else {
                    return
                }
                self.lineButtonTouchPoint?.y = currentPoint.y
                self.cropBottomConstraint?.constant = vConstant
                self.dimLayerMask(animated: false)
            default:
                let distance = (currentPoint.y - touchPoint.y)
                guard !self.minimumCropSizeReached(lineType: .bottom, distance: distance) else {
                    return
                }
                let leadConstraint = (self.cropLeadingConstraint?.constant ?? 0) + distance / 2
                let trailConstraint = (self.cropTrailingConstraint?.constant ?? 0) - distance / 2
                if leadConstraint > (self.cropLeadingInitialConstraint?.constant ?? 0) || trailConstraint < (self.cropTrailingInitialConstraint?.constant ?? 0) {
                    return
                }
                self.startAdjustmentBasedOnRatio(lineType: .bottom,
                                                 constant: vConstant,
                                                 currentPoint: currentPoint,
                                                 constraint1: leadConstraint,
                                                 constraint2: trailConstraint)
            }
        }
    }
    
    //Left Top Drag
    @objc func cropButtonLeftTopDrag(_ sender: LineButton, forEvent event: UIEvent) {
        guard let cropLeadingConstraint = self.cropLeadingConstraint,
              let cropTrailingConstraint = self.cropTrailingConstraint,
              let cropTopConstraint =  self.cropTopConstraint,
              let cropBottomConstraint =  self.cropBottomConstraint else { return }
        guard let touchPoint = self.lineButtonTouchPoint,
              let currentPoint = self.cropButtonDrag(sender, forEvent: event) else { return }
        self.dragLeftTopButton(currentPoint: currentPoint,
                               touchPoint: touchPoint,
                               constraintX: (lead: cropLeadingConstraint, trail: cropTrailingConstraint),
                               constraintY: (top: cropTopConstraint, bottom: cropBottomConstraint))
    }
    func dragLeftTopButton(currentPoint: CGPoint, touchPoint: CGPoint, constraintX: (lead: NSLayoutConstraint, trail: NSLayoutConstraint), constraintY: (top: NSLayoutConstraint, bottom: NSLayoutConstraint)) {
        let cropLimit = self.buttonSize.height * 2.5
        let vDistance = (currentPoint.y - touchPoint.y)
        let hDistance = (currentPoint.x - touchPoint.x)
        let vConstant = constraintY.top.constant - vDistance
        var hConstant = constraintX.lead.constant - vDistance
        switch self.ratioType {
        case .max:
            hConstant = constraintX.lead.constant - hDistance
            if hConstant < (self.cropLeadingInitialConstraint?.constant ?? 0) && vConstant < (self.cropTopInitialConstraint?.constant ?? 0) {
                if (cropView.frame.width - hDistance) > cropLimit {
                    self.cropLeadingConstraint?.constant = hConstant
                }
                if (cropView.frame.height - vDistance) > cropLimit {
                    self.cropTopConstraint?.constant = vConstant
                }
                self.dimLayerMask(animated: false)
            }
        default:
            guard !self.minimumCropSizeReached(lineType: .leftTopCorner, distance: vDistance) else {
                return
            }
            if hConstant < (self.cropLeadingInitialConstraint?.constant ?? 0) && vConstant < (self.cropTopInitialConstraint?.constant ?? 0) {
                self.cropLeadingConstraint?.constant = hConstant
                self.cropTopConstraint?.constant = vConstant
                self.dimLayerMask(animated: false)
            }
        }
    }
    
    //Left Bottom Drag
    @objc func cropButtonLeftBottomDrag(_ sender: LineButton, forEvent event: UIEvent) {
        guard let cropLeadingConstraint = self.cropLeadingConstraint,
              let cropTrailingConstraint = self.cropTrailingConstraint,
              let cropTopConstraint =  self.cropTopConstraint,
              let cropBottomConstraint =  self.cropBottomConstraint else { return }
        guard let touchPoint = self.lineButtonTouchPoint,
              let currentPoint = self.cropButtonDrag(sender, forEvent: event) else { return }
        self.dragLeftBottomButton(currentPoint: currentPoint,
                                  touchPoint: touchPoint,
                                  constraintX: (lead: cropLeadingConstraint, trail: cropTrailingConstraint),
                                  constraintY: (top: cropTopConstraint, bottom: cropBottomConstraint))

    }
    func dragLeftBottomButton(currentPoint: CGPoint, touchPoint: CGPoint, constraintX: (lead: NSLayoutConstraint, trail: NSLayoutConstraint), constraintY: (top: NSLayoutConstraint, bottom: NSLayoutConstraint)) {
        let cropLimit = self.buttonSize.height * 2.5
        var vDistance = (currentPoint.y - touchPoint.y)
        let hDistance = (currentPoint.x - touchPoint.x)
        var vConstant = constraintY.bottom.constant - vDistance
        var hConstant = constraintX.lead.constant + vDistance
        
        switch self.ratioType {
        case .max:
            vDistance = (touchPoint.y - currentPoint.y)
            vConstant = constraintY.bottom.constant + vDistance
            hConstant = constraintX.lead.constant - hDistance
            
            if hConstant < (self.cropLeadingInitialConstraint?.constant ?? 0) && vConstant > (self.cropBottomInitialConstraint?.constant ?? 0) {
                if (cropView.frame.width - hDistance) > cropLimit {
                    self.cropLeadingConstraint?.constant = hConstant
                }
                if (cropView.frame.height - vDistance) > cropLimit {
                    self.cropBottomConstraint?.constant = vConstant
                }
                self.lineButtonTouchPoint?.y = currentPoint.y
                self.dimLayerMask(animated: false)
            }
        default:
            guard !self.minimumCropSizeReached(lineType: .leftBottomCorner, distance: vDistance) else {
                return
            }
            if hConstant < (self.cropLeadingInitialConstraint?.constant ?? 0) && vConstant > (self.cropBottomInitialConstraint?.constant ?? 0) {
                self.lineButtonTouchPoint?.y = currentPoint.y
                self.cropLeadingConstraint?.constant = hConstant
                self.cropBottomConstraint?.constant = vConstant
                self.dimLayerMask(animated: false)
            }
        }
    }
    
    //Right Top Drag
    @objc func cropButtonRightTopDrag(_ sender: LineButton, forEvent event: UIEvent) {
        guard let cropLeadingConstraint = self.cropLeadingConstraint,
              let cropTrailingConstraint = self.cropTrailingConstraint,
              let cropTopConstraint =  self.cropTopConstraint,
              let cropBottomConstraint =  self.cropBottomConstraint else { return }
        guard let touchPoint = self.lineButtonTouchPoint,
              let currentPoint = self.cropButtonDrag(sender, forEvent: event) else { return }
        self.dragRightTopButton(currentPoint: currentPoint,
                                touchPoint: touchPoint,
                                constraintX: (lead: cropLeadingConstraint, trail: cropTrailingConstraint),
                                constraintY: (top: cropTopConstraint, bottom: cropBottomConstraint))
    }
    func dragRightTopButton(currentPoint: CGPoint, touchPoint: CGPoint, constraintX: (lead: NSLayoutConstraint, trail: NSLayoutConstraint), constraintY: (top: NSLayoutConstraint, bottom: NSLayoutConstraint)) {
        let cropLimit = self.buttonSize.height * 2.5
        let vDistance = (currentPoint.y - touchPoint.y)
        var hDistance = (currentPoint.x - touchPoint.x)
        var vConstant = constraintY.top.constant - vDistance
        var hConstant = constraintX.trail.constant + vDistance
        
        switch self.ratioType {
        case .max:
            hDistance = (touchPoint.x - currentPoint.x)
            vConstant = constraintY.top.constant - vDistance
            hConstant = constraintX.trail.constant + hDistance
            
            if hConstant > (self.cropTrailingInitialConstraint?.constant ?? 0) && vConstant < (self.cropTopInitialConstraint?.constant ?? 0) {
                if (cropView.frame.width - hDistance) > cropLimit {
                    self.cropTrailingConstraint?.constant = hConstant
                }
                if (cropView.frame.height - vDistance) > cropLimit {
                    self.cropTopConstraint?.constant = vConstant
                }
                self.lineButtonTouchPoint?.x = currentPoint.x
                self.dimLayerMask(animated: false)
            }
        default:
            guard !self.minimumCropSizeReached(lineType: .rightTopCorner, distance: vDistance) else {
                return
            }
            if hConstant > (self.cropTrailingInitialConstraint?.constant ?? 0) && vConstant < (self.cropTopInitialConstraint?.constant ?? 0) {
                self.lineButtonTouchPoint?.x = currentPoint.x
                self.cropTrailingConstraint?.constant = hConstant
                self.cropTopConstraint?.constant = vConstant
                self.dimLayerMask(animated: false)
            }
        }
    }
    
    //Right Bottom Drag
    @objc func cropButtonRightBottomDrag(_ sender: LineButton, forEvent event: UIEvent) {
        guard let cropLeadingConstraint = self.cropLeadingConstraint,
              let cropTrailingConstraint = self.cropTrailingConstraint,
              let cropTopConstraint =  self.cropTopConstraint,
              let cropBottomConstraint =  self.cropBottomConstraint else { return }
        guard let touchPoint = self.lineButtonTouchPoint,
              let currentPoint = self.cropButtonDrag(sender, forEvent: event) else { return }
        self.dragRightBottomButton(currentPoint: currentPoint,
                                   touchPoint: touchPoint,
                                   constraintX: (lead: cropLeadingConstraint, trail: cropTrailingConstraint),
                                   constraintY: (top: cropTopConstraint, bottom: cropBottomConstraint))
    }
    func dragRightBottomButton(currentPoint: CGPoint, touchPoint: CGPoint, constraintX: (lead: NSLayoutConstraint, trail: NSLayoutConstraint), constraintY: (top: NSLayoutConstraint, bottom: NSLayoutConstraint)) {
        let cropLimit = self.buttonSize.height * 2.5
        var vDistance = (currentPoint.y - touchPoint.y)
        var hDistance = (currentPoint.x - touchPoint.x)
        var vConstant = constraintY.bottom.constant - vDistance
        var hConstant = constraintX.trail.constant - vDistance
        
        switch self.ratioType {
        case .max:
            vDistance = (touchPoint.y - currentPoint.y)
            hDistance = (touchPoint.x - currentPoint.x)
            vConstant = constraintY.bottom.constant + vDistance
            hConstant = constraintX.trail.constant + hDistance
            
            if hConstant > (self.cropTrailingInitialConstraint?.constant ?? 0) && vConstant > (self.cropBottomInitialConstraint?.constant ?? 0) {
                if (cropView.frame.width - hDistance) > cropLimit {
                    self.cropTrailingConstraint?.constant = hConstant
                }
                if (cropView.frame.height - vDistance) > cropLimit {
                    self.cropBottomConstraint?.constant = vConstant
                }
                self.lineButtonTouchPoint?.x = currentPoint.x
                self.lineButtonTouchPoint?.y = currentPoint.y
                self.dimLayerMask(animated: false)
            }
        default:
            guard !self.minimumCropSizeReached(lineType: .rightBottomCorner, distance: vDistance) else {
                return
            }
            if hConstant > (self.cropTrailingInitialConstraint?.constant ?? 0) && vConstant > (cropBottomInitialConstraint?.constant ?? 0) {
                self.lineButtonTouchPoint?.x = currentPoint.x
                self.lineButtonTouchPoint?.y = currentPoint.y
                self.cropTrailingConstraint?.constant = hConstant
                self.cropBottomConstraint?.constant = vConstant
                self.dimLayerMask(animated: false)
            }
        }
    }

    private func minimumCropSizeReached(lineType: ButtonLineType, distance: CGFloat) -> Bool {
        let point = (lineType == .bottom || lineType == .right || lineType == .leftBottomCorner || lineType == .rightBottomCorner) ? -distance : distance
        let cropLimit = self.buttonSize.height * 2.5
        
        switch self.ratioType {
           case .max:
               if (distance < cropLimit) {
                   return true
               }
           case .square:
               if (cropView.frame.height - point) < cropLimit {
                   return true
               }
           case .rect4x3:
               if (cropView.frame.height - point) < cropLimit {
                   return true
               }
           case .rect3x4:
               if (cropView.frame.width - point) < cropLimit {
                   return true
               }
           }
        return false
    }
    
    private func startAdjustmentBasedOnRatio(lineType: ButtonLineType, constant: CGFloat, currentPoint: CGPoint, constraint1: CGFloat, constraint2: CGFloat) {
        switch lineType {
        case .bottom:
            self.lineButtonTouchPoint?.x = currentPoint.x
            self.lineButtonTouchPoint?.y = currentPoint.y
            self.cropLeadingConstraint?.constant = constraint1
            self.cropTrailingConstraint?.constant = constraint2
            self.cropBottomConstraint?.constant = constant
        case .right:
            self.lineButtonTouchPoint?.x = currentPoint.x
            self.lineButtonTouchPoint?.y = currentPoint.y
            self.cropTopConstraint?.constant = constraint1
            self.cropBottomConstraint?.constant = constraint2
            self.cropTrailingConstraint?.constant = constant
        case .left:
            self.cropTopConstraint?.constant = constraint1
            self.cropBottomConstraint?.constant = constraint2
            self.cropLeadingConstraint?.constant = constant
        case .top:
            self.cropLeadingConstraint?.constant = constraint1
            self.cropTrailingConstraint?.constant = constraint2
            self.cropTopConstraint?.constant = constant
        default:
            break
        }
        self.dimLayerMask(animated: false)
    }
}

extension ImageCropView: LineButtonDelegate {
    // When highlighted on the line button disappears, Enable interaction for all buttons.
    func lineButtonUnHighlighted() {
        self.lineButtonTouchPoint = nil
        self.dimLayerMask(animated: false)
        self.lineButtonGroup
            .forEach { $0.isUserInteractionEnabled = true }
    }
}

extension ImageCropView: CropViewDelegate {
    
    private func imageFrame() -> CGRect {
        let edgeInset = initialEdgeInset
        let width = self.bounds.width - (edgeInset.left + edgeInset.right)
        let height = self.bounds.height - (edgeInset.top + edgeInset.bottom)
        let frame = CGRect.init(origin: CGPoint.init(x: edgeInset.left, y: edgeInset.top),
                                size: CGSize.init(width: width, height: height))
        return frame
    }
    
    func cropView(_ view: CropView, panGesture sender: UIPanGestureRecognizer) {
        let point = sender.location(in: self)
        if sender.state == .began {
            view.initialTouchPoint = point
            view.initialFrame = view.frame
            return
        }
        guard sender.state == .changed || sender.state == .ended else { return }
        let distancePoint = CGPoint.init(x: view.initialTouchPoint.x - point.x, y: view.initialTouchPoint.y - point.y)
        var destinationRect = CGRect.init(origin: CGPoint.init(x: view.initialFrame.minX - distancePoint.x, y: view.initialFrame.minY - distancePoint.y), size: view.frame.size)
        let outerFrame = self.imageFrame()
        if !((outerFrame.minX <= destinationRect.minX) && (outerFrame.maxX >= destinationRect.maxX)){
            destinationRect.origin.x = view.frame.origin.x
        }
        if !((outerFrame.minY <= destinationRect.minY) && (outerFrame.maxY >= destinationRect.maxY)) {
            destinationRect.origin.y = view.frame.origin.y
        }
        view.center = CGPoint.init(x: destinationRect.midX, y: destinationRect.midY)
        self.cropLeadingConstraint?.constant = -destinationRect.minX
        self.cropTrailingConstraint?.constant = self.bounds.maxX - view.frame.maxX
        self.cropTopConstraint?.constant = -destinationRect.minY
        self.cropBottomConstraint?.constant = self.bounds.maxY - view.frame.maxY
        self.dimLayerMask(animated: false)
    }
}
