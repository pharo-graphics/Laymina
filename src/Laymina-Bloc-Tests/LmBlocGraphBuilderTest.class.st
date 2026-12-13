"
I check `LmBlocGraphBuilder`: measured leaf extents, element positions, nesting of child and edge elements, polyline geometry, arrowheads, relayout, the highlight of a node and its neighbors (from code and on hover), and rendering of the default elements.
"
Class {
	#name : 'LmBlocGraphBuilderTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Bloc-Tests',
	#package : 'Laymina-Bloc-Tests'
}

{ #category : 'helpers' }
LmBlocGraphBuilderTest >> arrowheadOf: aBuilder [

	^ aBuilder arrowheadElementFor: aBuilder graph edges first
]

{ #category : 'helpers' }
LmBlocGraphBuilderTest >> boundsOfArrowheadOf: aBuilder [
	"Answer the bounds of the arrowhead of the first edge, in the coordinates of the graph element."

	| arrowhead |
	arrowhead := self arrowheadOf: aBuilder.
	^ arrowhead parent position + arrowhead position extent: arrowhead extent
]

{ #category : 'helpers' }
LmBlocGraphBuilderTest >> builderOnLine: aLineLayout [
	"Answer a builder on two boxes of 20 @ 10, a and b, 30 apart along aLineLayout, with an edge from a to b."

	| graph |
	graph := LmGraph new.
	graph layout: (aLineLayout
		 gap: 30;
		 yourself).
	graph nodes: #( #a #b ) extent: [ :each | 20 @ 10 ].
	graph addEdgeFromModel: #a toModel: #b.
	^ LmBlocGraphBuilder on: graph
]

{ #category : 'tests - collapsing' }
LmBlocGraphBuilderTest >> builderOnNested [
	"Answer a built, collapsible builder on p holding p1 and p2, and x, with edges p1 -> p2 and x -> p2."

	| graph builder |
	graph := LmGraph new.
	graph nodes: #( #p #x ) extent: [ :each | 30 @ 20 ] children: [ :each |
		each = #p
			ifTrue: [ #( #p1 #p2 ) ]
			ifFalse: [ #(  ) ] ].
	graph
		addEdgeFromModel: #p1 toModel: #p2;
		addEdgeFromModel: #x toModel: #p2.
	builder := (LmBlocGraphBuilder on: graph)
		           collapsible: true;
		           yourself.
	builder build.
	^ builder
]

{ #category : 'helpers' }
LmBlocGraphBuilderTest >> builderOnPath [
	"Answer a built builder on three boxes in a line, a, b and c, with an edge from a to b and one from b to c."

	| builder |
	builder := self builderWithBoxes.
	builder nodes: #( #a #b #c ).
	builder graph addEdgeFromModel: #a toModel: #b.
	builder graph addEdgeFromModel: #b toModel: #c.
	builder build.
	^ builder
]

{ #category : 'tests - floating labels' }
LmBlocGraphBuilderTest >> builderOnPathWithFloatingLabels [

	| builder |
	builder := self builderWithBoxes.
	builder floatingLabels: LmFloatingLabels new.
	builder nodes: #( #a #b #c ).
	builder graph addEdgeFromModel: #a toModel: #b.
	builder build forceLayout.
	^ builder
]

{ #category : 'private' }
LmBlocGraphBuilderTest >> builderWithBoxes [
	"Leaves are plain 20 @ 10 elements."

	| builder |
	builder := LmBlocGraphBuilder new.
	builder nodeShape: [ :each |
		BlElement new
			extent: 20 @ 10;
			yourself ].
	builder layout: (LmHorizontalLineLayout new
		 gap: 5;
		 yourself).
	^ builder
]

{ #category : 'tests - circles' }
LmBlocGraphBuilderTest >> circleBuilderOn: anArray weight: aNumber [

	| builder |
	builder := LmBlocGraphBuilder new.
	builder layout: (LmCirclePackLayout new
		 weight: [ :model | aNumber ];
		 yourself).
	builder nodes: anArray.
	builder build forceLayout.
	^ builder
]

{ #category : 'helpers' }
LmBlocGraphBuilderTest >> edgeElementOf: aBuilder from: aSource to: aTarget [

	^ aBuilder edgeElementFor:
		  (aBuilder graph edges detect: [ :each | each source model = aSource and: [ each target model = aTarget ] ])
]

{ #category : 'tests - floating labels' }
LmBlocGraphBuilderTest >> floatingLabelOf: aBuilder [

	^ aBuilder container childWithId: #lmFloatingLabel ifNone: [ nil ]
]

{ #category : 'helpers' }
LmBlocGraphBuilderTest >> isDimmed: anElement [

	^ anElement opacity < 1
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> labelledBuilder [

	| builder |
	builder := LmBlocGraphBuilder new.
	builder nodes: #( #a #b ).
	builder edgesToAll: [ :each |
		each = #a
			ifTrue: [ #( #b ) ]
			ifFalse: [ #(  ) ] ].
	builder edgeLabel: [ :edge | edge source model , ' to ' , edge target model ].
	builder layout: LmSugiyamaLayout new.
	builder router: LmPolylineRouter new.
	builder build forceLayout.
	^ builder
]

{ #category : 'tests - arrowheads' }
LmBlocGraphBuilderTest >> testArrowheadExtentGivesItsLengthAndWidth [

	| builder |
	builder := self builderOnLine: LmVerticalLineLayout new.
	builder arrowheadExtent: 12 @ 10.
	builder build forceLayout.
	self assert: (self arrowheadOf: builder) extent equals: 10 @ 12
]

{ #category : 'tests - arrowheads' }
LmBlocGraphBuilderTest >> testArrowheadPointsAlongTheLastSegment [

	| vertical horizontal |
	vertical := self builderOnLine: LmVerticalLineLayout new.
	vertical build forceLayout.
	horizontal := self builderOnLine: LmHorizontalLineLayout new.
	horizontal build forceLayout.
	self assert: (self arrowheadOf: vertical) extent equals: 6 @ 8.
	self assert: (self arrowheadOf: horizontal) extent equals: 8 @ 6.
	self assert: (self boundsOfArrowheadOf: horizontal) rightCenter equals: 50 @ 5
]

{ #category : 'tests - arrowheads' }
LmBlocGraphBuilderTest >> testArrowheadTakesThePaintOfItsEdge [

	| builder |
	builder := self builderOnLine: LmVerticalLineLayout new.
	builder edgeShape: [ :edge |
		BlElement new
			border: (BlBorder paint: Color red width: 2);
			yourself ].
	builder build.
	self assert: (self arrowheadOf: builder) background paint color equals: Color red
]

{ #category : 'tests - arrowheads' }
LmBlocGraphBuilderTest >> testArrowheadTipIsAtTheEndOfTheRoute [

	| builder bounds |
	builder := self builderOnLine: LmVerticalLineLayout new.
	builder build forceLayout.
	bounds := self boundsOfArrowheadOf: builder.
	self assert: bounds bottomCenter equals: 10 @ 40
]

{ #category : 'tests - arrowheads' }
LmBlocGraphBuilderTest >> testArrowheadsCanBeLeftOut [

	| builder |
	builder := self builderOnLine: LmVerticalLineLayout new.
	builder arrowheads: false.
	builder build.
	self deny: (builder edgeElementFor: builder graph edges first) hasChildren
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testBuilderOnAGraphKeepsTheExtentsOfItsNodes [

	| graph builder |
	graph := LmGraph new.
	graph addNode: #a extent: 50 @ 30.
	graph addNode: #b extent: 8 @ 8.
	builder := LmBlocGraphBuilder on: graph.
	builder build forceLayout.
	self assert: (builder elementFor: #a) extent equals: 50 @ 30.
	self assert: (builder elementFor: #b) extent equals: 8 @ 8
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testBuilderOnAGraphUsesItsLayout [

	| graph builder |
	graph := LmGraph new.
	graph layout: (LmVerticalLineLayout new
		 gap: 5;
		 yourself).
	graph nodes: #( #a #b ) extent: [ :each | 20 @ 10 ].
	builder := LmBlocGraphBuilder on: graph.
	builder build forceLayout.
	self assert: (builder elementFor: #b) position equals: 0 @ 15
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testChildElementsLiveInTheirCompoundElement [

	| builder parent |
	builder := self builderWithBoxes.
	builder nodes: #( #p ) children: [ :each |
		each = #p
			ifTrue: [ #( #a ) ]
			ifFalse: [ #(  ) ] ].
	builder build forceLayout.
	parent := builder elementFor: #p.
	self assert: (builder elementFor: #a) parent identicalTo: parent.
	self assert: (builder elementFor: #a) position equals: 10 @ 10.
	self assert: parent extent equals: 40 @ 30
]

{ #category : 'tests - circles' }
LmBlocGraphBuilderTest >> testCircleContainerLabelIsMovedOnlyOnce [

	| builder element |
	builder := LmBlocGraphBuilder new.
	builder layout: LmCirclePackLayout new.
	builder nodes: #( 'box' ) children: [ :each |
		each = 'box'
			ifTrue: [ #( 1 2 3 ) ]
			ifFalse: [ #(  ) ] ].
	builder build.
	builder relayout.
	element := builder elementFor: 'box'.
	self assert: (element children count: [ :each | each id isNotNil and: [ each id asSymbol = #lmCircleLabels ] ]) equals: 1.
	self assert: (element childWithId: #lmCircleLabels) children size equals: 1
]

{ #category : 'tests - circles' }
LmBlocGraphBuilderTest >> testCircleContainerShowsItsLabelInsideAtTheTop [

	| builder element label |
	builder := LmBlocGraphBuilder new.
	builder layout: LmCirclePackLayout new.
	builder nodes: #( 'box' ) children: [ :each |
		each = 'box'
			ifTrue: [ #( 1 2 3 ) ]
			ifFalse: [ #(  ) ] ].
	builder build forceLayout.
	element := builder elementFor: 'box'.
	label := (element childWithId: #lmCircleLabels) children first.
	self assert: label isVisible.
	self assert: (label bounds center x - (element extent x / 2)) abs < 1.
	self assert: label bounds top >= 3.
	self assert: label bounds top < (element extent y / 4)
]

{ #category : 'tests - circles' }
LmBlocGraphBuilderTest >> testCircleLeafCentersItsLabel [

	| element label |
	element := (self circleBuilderOn: #( 'a' ) weight: 400) elementFor: 'a'.
	label := element children first.
	self assert: label isVisible.
	self assert: (label bounds center x - (element extent x / 2)) abs < 1.
	self assert: (label bounds center y - (element extent y / 2)) abs < 1
]

{ #category : 'tests - circles' }
LmBlocGraphBuilderTest >> testCircleLeafHidesALabelWiderThanItself [

	| element |
	element := (self circleBuilderOn: #( 'aVeryLongNameIndeed' ) weight: 100) elementFor: 'aVeryLongNameIndeed'.
	self deny: element children first isVisible
]

{ #category : 'tests - circles' }
LmBlocGraphBuilderTest >> testCircleLeafHidesItsLabelUnderALineOfText [

	| element |
	element := (self circleBuilderOn: #( 'a' ) weight: 25) elementFor: 'a'.
	self deny: element children first isVisible
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testCirclePackNodesAreDrawnAsCircles [

	| builder |
	builder := LmBlocGraphBuilder new.
	builder layout: LmCirclePackLayout new.
	builder nodes: #( 1 2 ).
	builder build forceLayout.
	self assert: ((builder elementFor: 1) geometry isKindOf: BlCircleGeometry).
	self assert: (builder elementFor: 1) extent x closeTo: (builder elementFor: 1) extent y
]

{ #category : 'tests - collapsing' }
LmBlocGraphBuilderTest >> testCollapsingAnimatesWithATransitionDuration [
	"p1 and p2 are hidden once p collapses: they get elements of their own while they shrink into p, and so do the edges p1 -> p2 and x -> p2 (x -> p takes the place of the latter)."

	| builder |
	builder := self builderOnNested.
	builder transitionDuration: 300 milliSeconds.
	builder toggleCollapsed: #p.
	self assert: (builder container taskQueue tasks anySatisfy: [ :each | each isKindOf: BlNumberTransition ]).
	self assert: builder container children size equals: builder graph nodes size + builder graph edges size + 2 + 2
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testCurvedEdgeElementFollowsTheFlattenedCurve [

	| builder edge element route |
	builder := LmBlocGraphBuilder new.
	builder nodes: #( #a #b #c ).
	builder edgesToAll: [ :each |
		each = #a
			ifTrue: [ #( #b #c ) ]
			ifFalse: [
				each = #b
					ifTrue: [ #( #c ) ]
					ifFalse: [ #(  ) ] ] ].
	builder layout: LmSugiyamaLayout new.
	builder router: LmSplineRouter new.
	builder build forceLayout.
	edge := builder graph edges detect: [ :each | each source model = #a and: [ each target model = #c ] ].
	route := builder result routeOf: edge.
	element := builder edgeElementFor: edge.
	self assert: route isCurved.
	self assert: element geometry vertices size equals: route drawnPoints size.
	self assert: element geometry vertices size > route points size
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testDefaultElementsRender [

	| builder form |
	builder := LmBlocGraphBuilder new.
	builder nodes: #( 1 2 ).
	builder graph addEdgeFromModel: 1 toModel: 2.
	form := builder build asForm.
	self assert: form extent equals: builder container extent asIntegerPoint
]

{ #category : 'tests - collapsing' }
LmBlocGraphBuilderTest >> testDoubleClickOnACompoundNodeCollapsesIt [
	"A double click on p1 collapses p, the compound node holding it; one on p, now collapsed, expands it."

	| builder |
	builder := self builderOnNested.
	BlEvent fireEvent: BlDoubleClickEvent new target: (builder elementFor: #p1).
	self assert: (builder collapsedModels includes: #p).
	BlEvent fireEvent: BlDoubleClickEvent new target: (builder elementFor: #p).
	self assert: builder collapsedModels isEmpty
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testEdgeElementFollowsTheRoute [

	| builder edge element |
	builder := self builderWithBoxes.
	builder nodes: #( #a #b ).
	edge := builder graph addEdgeFromModel: #a toModel: #b.
	builder build forceLayout.
	element := builder edgeElementFor: edge.
	self assert: element parent identicalTo: builder container.
	self assert: element position equals: 20 @ 5.
	self assert: element geometry vertices asArray equals: {
		(0 @ 0).
		(5 @ 0) }
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testEdgeElementLivesInTheCommonContainerElement [

	| builder edge |
	builder := self builderWithBoxes.
	builder nodes: #( #p ) children: [ :each |
		each = #p
			ifTrue: [ #( #a #b ) ]
			ifFalse: [ #(  ) ] ].
	edge := builder graph addEdgeFromModel: #a toModel: #b.
	builder build.
	self assert: (builder edgeElementFor: edge) parent identicalTo: (builder elementFor: #p)
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testEdgeLabelElementGoesWhereTheRoutePutsTheLabel [

	| builder edge |
	builder := self labelledBuilder.
	edge := builder graph edges first.
	self assert: (builder labelElementFor: edge) position equals: (builder result routeOf: edge) labelBounds origin
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testEdgeLabelGivesItsEdgeTheExtentOfItsElement [

	| builder edge |
	builder := self labelledBuilder.
	edge := builder graph edges first.
	self assert: edge hasLabel.
	self assert: edge labelExtent equals: (builder labelElementFor: edge) extent
]

{ #category : 'tests - circles' }
LmBlocGraphBuilderTest >> testEdgeOfADraggedCircleEndsOnTheCircles [

	| builder source target route sourceBounds targetBounds |
	builder := self circleBuilderOn: #( 1 2 ) weight: 100.
	source := builder graph nodeFor: 1.
	target := builder graph nodeFor: 2.
	builder graph addEdgeFrom: source to: target.
	builder build forceLayout.
	builder move: source to: (builder movedBoundsOf: source) origin + (0 @ 40).
	route := builder movedRouteOf: builder graph edges first.
	sourceBounds := builder movedBoundsOf: source.
	targetBounds := builder movedBoundsOf: target.
	self assert: (route points first distanceTo: sourceBounds floatCenter) closeTo: sourceBounds width / 2.
	self assert: (route points last distanceTo: targetBounds floatCenter) closeTo: targetBounds width / 2
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testElementsArePlacedAsTheResultSays [

	| builder |
	builder := self builderWithBoxes.
	builder nodes: #( #a #b ).
	builder build forceLayout.
	self assert: (builder elementFor: #b) position equals: 25 @ 0.
	self assert: builder container extent equals: 45 @ 10
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testHiddenEdgeHasNoElementInTheGraph [

	| builder |
	builder := self builderWithBoxes.
	builder layout: (LmTreeMapLayout new
		 extent: 200 @ 100;
		 yourself).
	builder nodes: #( #a #b ).
	builder graph addEdgeFromModel: #a toModel: #b.
	builder build.
	self deny: (builder edgeElementFor: builder graph edges first) hasParent
]

{ #category : 'tests - highlight' }
LmBlocGraphBuilderTest >> testHighlightDimsTheEdgesNotTouchingTheNode [

	| builder |
	builder := self builderOnPath.
	builder highlight: #a.
	self assert: (self isDimmed: (self edgeElementOf: builder from: #b to: #c))
]

{ #category : 'tests - highlight' }
LmBlocGraphBuilderTest >> testHighlightDimsTheOtherLeaves [

	| builder |
	builder := self builderOnPath.
	builder highlight: #a.
	self assert: (self isDimmed: (builder elementFor: #c))
]

{ #category : 'tests - highlight' }
LmBlocGraphBuilderTest >> testHighlightDoesNotDimCompoundElements [

	| builder |
	builder := self builderWithBoxes.
	builder nodes: #( #p #q ) children: [ :each |
		each = #p
			ifTrue: [ #( #a ) ]
			ifFalse: [ #(  ) ] ].
	builder build.
	builder highlight: #q.
	self deny: (self isDimmed: (builder elementFor: #p)).
	self assert: (self isDimmed: (builder elementFor: #a))
]

{ #category : 'tests - highlight' }
LmBlocGraphBuilderTest >> testHighlightKeepsTheEdgesOfTheNode [

	| builder |
	builder := self builderOnPath.
	builder highlight: #b.
	self deny: (self isDimmed: (self edgeElementOf: builder from: #a to: #b)).
	self deny: (self isDimmed: (self edgeElementOf: builder from: #b to: #c))
]

{ #category : 'tests - highlight' }
LmBlocGraphBuilderTest >> testHighlightKeepsTheNodeAndItsNeighbors [

	| builder |
	builder := self builderOnPath.
	builder highlight: #a.
	self deny: (self isDimmed: (builder elementFor: #a)).
	self deny: (self isDimmed: (builder elementFor: #b))
]

{ #category : 'tests - highlight' }
LmBlocGraphBuilderTest >> testHoverHighlightCanBeTurnedOff [

	| builder |
	builder := self builderWithBoxes.
	builder highlightsOnHover: false.
	builder nodes: #( #a #b ).
	builder build.
	BlEvent fireEvent: BlMouseEnterEvent new target: (builder elementFor: #a).
	self deny: (self isDimmed: (builder elementFor: #b))
]

{ #category : 'tests - floating labels' }
LmBlocGraphBuilderTest >> testHoveringALeafFloatsItsLabel [

	| builder label |
	builder := self builderOnPathWithFloatingLabels.
	BlEvent fireEvent: BlMouseEnterEvent new target: (builder elementFor: #a).
	label := self floatingLabelOf: builder.
	self assert: (label
		 allChildrenBreadthFirstDetect: [ :each | (each isKindOf: BlTextElement) and: [ each text asString = #a printString ] ]
		 ifFound: [ :each | true ]
		 ifNone: [ false ])
]

{ #category : 'tests - highlight' }
LmBlocGraphBuilderTest >> testHoveringALeafHighlightsIt [

	| builder |
	builder := self builderOnPath.
	BlEvent fireEvent: BlMouseEnterEvent new target: (builder elementFor: #a).
	self assert: (self isDimmed: (builder elementFor: #c))
]

{ #category : 'tests - floating labels' }
LmBlocGraphBuilderTest >> testHoveringAnotherLeafMovesTheFloatingLabel [

	| builder |
	builder := self builderOnPathWithFloatingLabels.
	BlEvent fireEvent: BlMouseEnterEvent new target: (builder elementFor: #a).
	BlEvent fireEvent: BlMouseEnterEvent new target: (builder elementFor: #b).
	BlEvent fireEvent: BlMouseLeaveEvent new target: (builder elementFor: #a).
	self
		assert: (builder container children count: [ :each | each id isNotNil and: [ each id asSymbol = #lmFloatingLabel ] ])
		equals: 1
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testLeafElementTakesTheExtentAStretchingFlowGivesIt [

	| builder |
	builder := LmBlocGraphBuilder new.
	builder nodeShape: [ :each |
		BlElement new
			extent: (each = #tall
				 ifTrue: [ 20 @ 30 ]
				 ifFalse: [ 20 @ 10 ]);
			yourself ].
	builder layout: (LmFlowLayout new
		 alignment: #stretch;
		 yourself).
	builder nodes: #( #tall #small ).
	builder build forceLayout.
	self assert: (builder elementFor: #small) extent equals: 20 @ 30
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testLeafElementTakesTheExtentATreeMapGivesIt [

	| builder |
	builder := self builderWithBoxes.
	builder layout: (LmTreeMapLayout new
		 extent: 200 @ 100;
		 yourself).
	builder nodes: #( #a #b ).
	builder build forceLayout.
	self assert: (builder elementFor: #b) extent equals: 100 @ 100
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testLeafExtentIsMeasuredFromItsElement [

	| builder |
	builder := self builderWithBoxes.
	builder nodes: #( #a ).
	builder build.
	self assert: (builder graph nodeFor: #a) extent equals: 20 @ 10
]

{ #category : 'tests - floating labels' }
LmBlocGraphBuilderTest >> testLeavingALeafRemovesItsFloatingLabel [

	| builder element |
	builder := self builderOnPathWithFloatingLabels.
	element := builder elementFor: #a.
	BlEvent fireEvent: BlMouseEnterEvent new target: element.
	BlEvent fireEvent: BlMouseLeaveEvent new target: element.
	self assert: (self floatingLabelOf: builder) isNil
]

{ #category : 'tests - highlight' }
LmBlocGraphBuilderTest >> testLeavingALeafRemovesItsHighlight [

	| builder element |
	builder := self builderOnPath.
	element := builder elementFor: #a.
	BlEvent fireEvent: BlMouseEnterEvent new target: element.
	BlEvent fireEvent: BlMouseLeaveEvent new target: element.
	self deny: (self isDimmed: (builder elementFor: #c))
]

{ #category : 'tests - highlight' }
LmBlocGraphBuilderTest >> testLeavingAnotherLeafKeepsTheHighlight [

	| builder |
	builder := self builderOnPath.
	BlEvent fireEvent: BlMouseEnterEvent new target: (builder elementFor: #a).
	BlEvent fireEvent: BlMouseLeaveEvent new target: (builder elementFor: #b).
	self assert: (self isDimmed: (builder elementFor: #c))
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testNoEdgeLabelByDefault [

	| builder |
	builder := LmBlocGraphBuilder new.
	builder nodes: #( #a #b ).
	builder graph addEdgeFromModel: #a toModel: #b.
	builder build.
	self deny: builder graph edges first hasLabel
]

{ #category : 'tests - floating labels' }
LmBlocGraphBuilderTest >> testNoFloatingLabelByDefault [

	| builder |
	builder := self builderOnPath.
	BlEvent fireEvent: BlMouseEnterEvent new target: (builder elementFor: #a).
	self assert: (self floatingLabelOf: builder) isNil
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testPanelShowsItsTitleAndTheMetricsOfItsGraph [

	| builder panel texts |
	builder := self builderOnLine: LmVerticalLineLayout new.
	panel := LmBlocGraphBuilder panelOf: builder titled: 'Line' extent: 400 @ 300.
	texts := panel children select: [ :each | each isKindOf: BlTextElement ] thenCollect: [ :each | each text asString ].
	self assert: texts asArray equals: {
		'Line'.
		builder result metrics summary }
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testRelayoutAppliesANewLayout [

	| builder |
	builder := self builderWithBoxes.
	builder nodes: #( #a #b ).
	builder build.
	builder layout: (LmVerticalLineLayout new
		 gap: 5;
		 yourself).
	builder relayout.
	builder container forceLayout.
	self assert: (builder elementFor: #b) position equals: 0 @ 15
]

{ #category : 'tests - arrowheads' }
LmBlocGraphBuilderTest >> testRelayoutKeepsOneArrowheadPerEdge [

	| builder |
	builder := self builderOnLine: LmVerticalLineLayout new.
	builder build.
	builder relayout.
	self assert: (builder edgeElementFor: builder graph edges first) childrenCount equals: 1
]

{ #category : 'tests - animating' }
LmBlocGraphBuilderTest >> testRelayoutWithATransitionDurationAnimates [

	| builder |
	builder := self builderOnPath.
	builder transitionDuration: 300 milliSeconds.
	builder relayout.
	self assert: (builder container taskQueue tasks anySatisfy: [ :each | each isKindOf: BlNumberTransition ])
]

{ #category : 'tests - animating' }
LmBlocGraphBuilderTest >> testRelayoutWithoutATransitionDurationDoesNotAnimate [

	| builder |
	builder := self builderOnPath.
	builder relayout.
	self deny: (builder container taskQueue tasks anySatisfy: [ :each | each isKindOf: BlNumberTransition ])
]

{ #category : 'tests - highlight' }
LmBlocGraphBuilderTest >> testRemoveHighlightShowsEverything [

	| builder |
	builder := self builderOnPath.
	builder highlight: #a.
	builder removeHighlight.
	self deny: (self isDimmed: (builder elementFor: #c)).
	self deny: (self isDimmed: (self edgeElementOf: builder from: #b to: #c))
]

{ #category : 'tests - animating' }
LmBlocGraphBuilderTest >> testRemovedNodesAndEdgesFadeOut [
	"From a line a b c with edges a -> b and b -> c to a line a b with a -> b: c and its edge get elements of their own while the drawing moves, opaque at 0 and transparent at 1, and taken out at the end."

	| first builder transition ghosts |
	first := self builderOnPath result.
	builder := self builderWithBoxes.
	builder nodes: #( #a #b ).
	builder graph addEdgeFromModel: #a toModel: #b.
	builder build.
	builder animateFrom: first duration: 300 milliSeconds.
	ghosts := builder container children reject: [ :each |
		          (builder graph nodes anySatisfy: [ :node | (builder elementFor: node model) == each ]) or: [
			          builder graph edges anySatisfy: [ :edge | (builder edgeElementFor: edge) == each ] ] ].
	self assert: ghosts size equals: 2.
	self assert: (ghosts collect: [ :each | each opacity ] as: Set) equals: (Set with: 1).
	builder container forceLayout.
	self assert: (ghosts detect: [ :each | each extent = (20 @ 10) ]) position equals: (first absoluteBoundsOfModel: #c) origin.
	transition := LmResultTransition from: first to: builder result.
	builder showTransition: transition at: 1.
	self assert: (ghosts collect: [ :each | each opacity ] as: Set) equals: (Set with: 0).
	builder removeGhosts.
	ghosts do: [ :each | self assert: each parent isNil ]
]

{ #category : 'tests - animating' }
LmBlocGraphBuilderTest >> testShowTransitionMovesKeptNodesAndFadesInNewOnes [
	"From a line a b c to the line c b a d: at 0 the elements are where the first result put them, d invisible; at 1 where the second result puts them."

	| first builder transition |
	first := self builderOnPath result.
	builder := self builderWithBoxes.
	builder nodes: #( #c #b #a #d ).
	builder graph addEdgeFromModel: #a toModel: #b.
	builder build.
	transition := LmResultTransition from: first to: builder result.
	builder showTransition: transition at: 0.
	builder container forceLayout.
	self assert: (builder elementFor: #a) position equals: (first boundsOfModel: #a) origin.
	self assert: (builder elementFor: #d) opacity equals: 0.
	builder showTransition: transition at: 0.5.
	builder container forceLayout.
	self
		assert: (builder elementFor: #a) position
		equals: (first boundsOfModel: #a) origin + (builder result boundsOfModel: #a) origin / 2.
	builder showTransition: transition at: 1.
	builder container forceLayout.
	#( #a #b #c #d ) do: [ :each |
		self assert: (builder elementFor: each) position equals: (builder result boundsOfModel: each) origin.
		self assert: (builder elementFor: each) opacity equals: 1 ]
]

{ #category : 'tests - floating labels' }
LmBlocGraphBuilderTest >> testTheFloatingLabelIsBesideItsNode [

	| builder label node |
	builder := self builderOnPathWithFloatingLabels.
	BlEvent fireEvent: BlMouseEnterEvent new target: (builder elementFor: #a).
	builder container forceLayout.
	label := (self floatingLabelOf: builder) bounds.
	node := builder movedBoundsOf: (builder graph nodeFor: #a).
	self assert: label bottom <= node top.
	self assert: label left + label right / 2 closeTo: node floatCenter x
]

{ #category : 'tests - collapsing' }
LmBlocGraphBuilderTest >> testToggleCollapsedCollapsesThenExpands [

	| builder full |
	builder := self builderOnNested.
	full := builder graph.
	builder toggleCollapsed: #p.
	self assert: (builder graph nodeFor: #p) isLeaf.
	self deny: (builder graph includesModel: #p1).
	self assert: builder graph edges size equals: 1.
	self assert: (builder result absoluteBoundsOfModel: #p) isNotNil.
	self assert: ((builder elementFor: #p) hasParent: builder container).
	builder toggleCollapsed: #p.
	self assertEmpty: builder collapsedModels.
	self assert: (builder graph includesModel: #p1).
	self assert: builder graph edges size equals: full edges size
]

{ #category : 'tests - circles' }
LmBlocGraphBuilderTest >> testTopOfALabelInACircle [

	self assert: (LmBlocGraphBuilder new topOfLabel: 50 inCircleOf: 200) closeTo: 100 - (100 squared - 27 squared) sqrt + 1.
	self assert: (LmBlocGraphBuilder new topOfLabel: 2 inCircleOf: 200) equals: 3.
	self assert: (LmBlocGraphBuilder new topOfLabel: 210 inCircleOf: 200) isNil
]
