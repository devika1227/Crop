//
//  LineButton.swift
//  Crop
//
//  Created by Devika on 28/11/2026.
//

import UIKit

protocol LineButtonDelegate: AnyObject {
    func lineButtonUnHighlighted()
}

// Side, Corner & Edge LineButton
class LineButton: UIButton {
    weak var delegate: LineButtonDelegate?
    private var type: ButtonLineType
    
    override var isHighlighted: Bool {
        didSet {
            if !self.isHighlighted {
                self.delegate?.lineButtonUnHighlighted()
            }
        }
    }
    
    init(_ type: ButtonLineType, buttonSize : CGSize) {
        self.type = type
        super.init(frame: CGRect(x: 0, y: 0, width: buttonSize.width, height: buttonSize.height))
        self.setTitle(nil, for: .normal)
        self.translatesAutoresizingMaskIntoConstraints = false
        self.alpha = 0
        self.adjustsImageWhenHighlighted = false
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func edgeLine(_ color: UIColor?) {
        self.setImage(self.type.view(color, self.frame.size)?.imageWithView?.withRenderingMode(.alwaysOriginal), for: .normal)
    }
}

enum ButtonLineType {
    case topCenter, leftCenter, rightCenter, bottomCenter
    case leftTopCorner, rightTopCorner, leftBottomCorner, rightBottomCorner
    case top, left, right, bottom
    
    var rotate: CGFloat {
        switch self {
        case .topCenter:
            return CGFloat.pi
        case .leftCenter:
            return CGFloat.pi/2
        case .rightCenter:
            return CGFloat.pi/2*3
        case .bottomCenter:
            return 0
            
        case .top:
            return CGFloat.pi
        case .left:
            return CGFloat.pi/2*3
        case .right:
            return CGFloat.pi/2
        case .bottom:
            return CGFloat.pi
      
            
        case .leftTopCorner:
            return 0
        case .rightTopCorner:
            return CGFloat.pi/2
        case .rightBottomCorner:
            return CGFloat.pi
        case .leftBottomCorner:
            return CGFloat.pi/2*3
        }
    }

    func view(_ color: UIColor?, _ buttonSize: CGSize) -> UIView? {
        var view: UIView?
        if self == .topCenter || self == .leftCenter || self == .rightCenter || self == .bottomCenter {
            view = ButtonLineType.EdgeView(self, color: color, buttonSize: buttonSize)
        } else if self == .leftTopCorner || self == .rightTopCorner || self == .leftBottomCorner || self == .rightBottomCorner {
            view = ButtonLineType.CornerView(self, color: color, buttonSize: buttonSize)
        }
        view?.isOpaque = false
        view?.tintColor = color
        return view
    }
    
    class LineView: UIView {
        var type: ButtonLineType
        var color: UIColor?
        let radius = 1.0
        let size = CropView.lineWidth * 1.5
        
        init(_ type: ButtonLineType, color: UIColor?, buttonSize: CGSize) {
            self.type = type
            self.color = color
            super.init(frame: CGRect(x: 0, y: 0, width: buttonSize.width, height: buttonSize.height))
        }
        
        required init?(coder aDecoder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }
        
        func apply(_ path: UIBezierPath) {
            let axis =  48.0/2
            var pathTransform  = CGAffineTransform.identity
            pathTransform = pathTransform.translatedBy(x: axis, y: axis)
            pathTransform = pathTransform.rotated(by: self.type.rotate)
            pathTransform = pathTransform.translatedBy(x: -axis, y: -axis)
            path.apply(pathTransform)
            path.closed()
            path.strokeFill(self.color ?? .clear)
        }
    }
 
    class CornerView: LineView {
        override func draw(_ rect: CGRect) {
            let roundRect1 = CGRect(x: 0, y: 0, width: rect.width/2, height: size)
            let path1: UIBezierPath = UIBezierPath(roundedRect: roundRect1, cornerRadius: radius)
            self.apply(path1)

            let roundRect2 = CGRect(x: 0, y: 0, width: size, height: rect.width/2)
            let path2: UIBezierPath = UIBezierPath(roundedRect: roundRect2, cornerRadius: radius)
            self.apply(path2)
        }
    }
    
    class EdgeView: LineView {
        override func draw(_ rect: CGRect) {
            let roundRect = CGRect(x: 0, y: 0, width: rect.width, height: size)
            let path: UIBezierPath = UIBezierPath(roundedRect: roundRect, cornerRadius: radius)
            self.apply(path)
        }
    }
}
