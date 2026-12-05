"
I check that an `LmZoomPanElement` fits its content at first, zooms around the pointer with the mouse wheel, pans when dragged and fits again on a double click. Events go through Bloc's event simulator, in a headless space.
"
Class {
	#name : 'LmZoomPanElementTest',
	#superclass : 'TestCase',
	#instVars : [
		'zoomPan',
		'content'
	],
	#category : 'Laymina-Bloc-Tests',
	#package : 'Laymina-Bloc-Tests'
}

{ #category : 'private' }
LmZoomPanElementTest >> boundsOf: anElement [
	"Answer the bounds of anElement in the zoom pan element."

	^ anElement bounds inParent asRectangle
]

{ #category : 'private' }
LmZoomPanElementTest >> contentPointUnder: aPoint [
	"Answer the point of the content shown at aPoint of the zoom pan element."

	^ content parentPointToLocal: aPoint
]

{ #category : 'running' }
LmZoomPanElementTest >> setUp [

	super setUp.
	content := BlElement new
		           extent: 400 @ 100;
		           yourself.
	zoomPan := LmZoomPanElement new
		           extent: 200 @ 200;
		           contentElement: content;
		           yourself
]

{ #category : 'private' }
LmZoomPanElementTest >> simulate: aBlock [
	"Run aBlock with the event simulator of the zoom pan element, in a space, and let the space settle."

	BlSpace simulate: zoomPan during: [ aBlock value: zoomPan eventSimulator ]
]

{ #category : 'tests' }
LmZoomPanElementTest >> testButtonsDoNotMoveWithTheContent [

	| before |
	self simulate: [ :simulator |  ].
	before := (self boundsOf: zoomPan zoomInButton).
	self simulate: [ :simulator | simulator dragBy: 30 @ 10 ].
	self assert: (self boundsOf: zoomPan zoomInButton) equals: before
]

{ #category : 'tests' }
LmZoomPanElementTest >> testButtonsFloatAtTheTopRight [

	self simulate: [ :simulator |  ].
	self assert: (self boundsOf: zoomPan zoomInButton) right <= 200.
	self assert: (self boundsOf: zoomPan zoomInButton) top >= 0.
	self assert: (self boundsOf: zoomPan zoomInButton) right > 150.
	self assert: (self boundsOf: zoomPan zoomOutButton) top >= (self boundsOf: zoomPan zoomInButton) bottom
]

{ #category : 'tests' }
LmZoomPanElementTest >> testButtonsStayInFrontOfNewContent [

	self simulate: [ :simulator |  ].
	zoomPan contentElement: (BlElement new
		 extent: 100 @ 100;
		 yourself).
	self assert: zoomPan children last equals: zoomPan zoomOutButton
]

{ #category : 'tests' }
LmZoomPanElementTest >> testContentGrowingIsFittedAgainUntilTheUserMovesIt [

	self simulate: [ :simulator |  ].
	content extent: 800 @ 100.
	self simulate: [ :simulator |  ].
	self assert: zoomPan scale equals: 1 / 4
]

{ #category : 'tests' }
LmZoomPanElementTest >> testContentGrowingKeepsTheViewTheUserChose [

	self simulate: [ :simulator |  ].
	self simulate: [ :simulator | simulator dragBy: 30 @ 10 ].
	content extent: 800 @ 100.
	self simulate: [ :simulator |  ].
	self assert: zoomPan scale equals: 1 / 2.
	self assert: zoomPan offset equals: 30 @ 85
]

{ #category : 'tests' }
LmZoomPanElementTest >> testContentIsDrawnWhereScaleAndOffsetSay [

	self simulate: [ :simulator |  ].
	self assert: (content localPointToParent: 0 @ 0) equals: 0 @ 75.
	self assert: (content localPointToParent: 400 @ 100) equals: 200 @ 125
]

{ #category : 'tests' }
LmZoomPanElementTest >> testContentIsFittedScaledDownAndCentered [

	self simulate: [ :simulator |  ].
	self assert: zoomPan scale equals: 1 / 2.
	self assert: zoomPan offset equals: 0 @ 75
]

{ #category : 'tests' }
LmZoomPanElementTest >> testDoubleClickFitsTheContentAgain [

	self simulate: [ :simulator |  ].
	self simulate: [ :simulator | simulator dragBy: 30 @ 10 ].
	self simulate: [ :simulator | simulator doubleClick ].
	self assert: zoomPan scale equals: 1 / 2.
	self assert: zoomPan offset equals: 0 @ 75
]

{ #category : 'tests' }
LmZoomPanElementTest >> testDraggingPansTheContent [

	self simulate: [ :simulator |  ].
	self simulate: [ :simulator | simulator dragBy: 30 @ 10 ].
	self assert: zoomPan offset equals: 30 @ 85
]

{ #category : 'tests' }
LmZoomPanElementTest >> testMinusButtonZoomsOut [

	self simulate: [ :simulator |  ].
	self simulate: [ :simulator | zoomPan zoomOutButton eventSimulator click ].
	self assert: zoomPan scale < (1 / 2)
]

{ #category : 'tests' }
LmZoomPanElementTest >> testNewContentIsFitted [

	| other |
	self simulate: [ :simulator |  ].
	self simulate: [ :simulator | simulator dragBy: 30 @ 10 ].
	other := BlElement new
		         extent: 100 @ 400;
		         yourself.
	zoomPan contentElement: other.
	self simulate: [ :simulator |  ].
	self assert: zoomPan scale equals: 1 / 2.
	self assert: zoomPan offset equals: 75 @ 0
]

{ #category : 'tests' }
LmZoomPanElementTest >> testPlusButtonZoomsInAroundTheCenter [

	| before after |
	self simulate: [ :simulator |  ].
	before := self contentPointUnder: 100 @ 100.
	self simulate: [ :simulator | zoomPan zoomInButton eventSimulator click ].
	after := self contentPointUnder: 100 @ 100.
	self assert: zoomPan scale > (1 / 2).
	self assert: (after x closeTo: before x).
	self assert: (after y closeTo: before y)
]

{ #category : 'tests' }
LmZoomPanElementTest >> testShiftWheelScrollsSideways [

	| offset |
	self simulate: [ :simulator |  ].
	offset := zoomPan offset.
	self
		wheelBy: 0 @ -1
		at: 100 @ 100
		shift: true
		ctrl: false.
	self assert: zoomPan offset equals: offset + (zoomPan scrollStep negated @ 0)
]

{ #category : 'tests' }
LmZoomPanElementTest >> testSmallContentIsNotEnlarged [

	content extent: 50 @ 50.
	self simulate: [ :simulator |  ].
	self assert: zoomPan scale equals: 1.
	self assert: zoomPan offset equals: 75 @ 75
]

{ #category : 'tests' }
LmZoomPanElementTest >> testWheelDownZoomsOut [

	self simulate: [ :simulator |  ].
	self
		wheelBy: 0 @ -1
		at: 100 @ 100
		shift: false
		ctrl: true.
	self assert: zoomPan scale < (1 / 2)
]

{ #category : 'tests' }
LmZoomPanElementTest >> testWheelScrollsTheContent [

	| scale offset |
	self simulate: [ :simulator |  ].
	scale := zoomPan scale.
	offset := zoomPan offset.
	self
		wheelBy: 0 @ -1
		at: 100 @ 100
		shift: false
		ctrl: false.
	self assert: zoomPan scale equals: scale.
	self assert: zoomPan offset equals: offset + (0 @ zoomPan scrollStep negated)
]

{ #category : 'tests' }
LmZoomPanElementTest >> testWheelUpZoomsInAroundThePointer [

	| before after |
	self simulate: [ :simulator |  ].
	before := self contentPointUnder: 100 @ 100.
	self
		wheelBy: 0 @ 1
		at: 100 @ 100
		shift: false
		ctrl: true.
	after := self contentPointUnder: 100 @ 100.
	self assert: zoomPan scale > (1 / 2).
	self assert: (after x closeTo: before x).
	self assert: (after y closeTo: before y)
]

{ #category : 'helpers' }
LmZoomPanElementTest >> wheelBy: aPoint at: aPosition shift: shiftBoolean ctrl: ctrlBoolean [
	"Simulate a wheel event of aPoint at aPosition with the shift and control keys held as given."

	self simulate: [ :simulator |
		simulator event: (BlMouseWheelEvent new
			 isTouch: false;
			 vector: aPoint asBlocVector;
			 position: aPosition;
			 modifiers: (BlKeyModifiers
				  shift: shiftBoolean
				  ctrl: ctrlBoolean
				  alt: false
				  cmd: false);
			 yourself) ]
]
